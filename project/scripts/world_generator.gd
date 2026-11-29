extends RefCounted
class_name WorldGenerator

const GenesisSpatial = preload("res://scripts/core/genesis_spatial.gd")
const GenesisSeed = preload("res://scripts/core/genesis_seed.gd")
const GenesisTerrain = preload("res://scripts/geography/genesis_terrain.gd")
const GenesisEnvironment = preload("res://scripts/environment/genesis_environment.gd")
const GenesisTreeGenerator = preload("res://scripts/vegetation/genesis_tree_generator.gd")

const CHANNEL_DEPTH: float = 1.65
const WATER_CLEARANCE: float = 0.16
const MIN_DRAINAGE_THRESHOLD: float = 13.0


static func generate(parent: Node3D, seed_value: int, config: Dictionary) -> Dictionary:
    var world_size: float = float(config.get("world_size", 256.0))
    var resolution: int = int(config.get("resolution", 128))
    var vegetation_attempts: int = int(config.get("vegetation_attempts", 4200))
    var spatial = config.get("spatial")

    if not spatial is GenesisSpatial or not spatial.is_valid():
        push_error("WorldGenerator requires a valid GenesisSpatial contract.")
        return {}

    var cell_size: Vector2 = spatial.get_cell_size_xz_m()
    if (
        spatial.cells_xz != Vector2i(resolution, resolution)
        or not is_equal_approx(spatial.world_size_xz_m.x, world_size)
        or not is_equal_approx(spatial.world_size_xz_m.y, world_size)
        or not is_equal_approx(cell_size.x, cell_size.y)
    ):
        push_error("M002.1 currently requires a square, uniform spatial grid.")
        return {}

    var terrain_seed = GenesisSeed.derive_noise_seed(seed_value, "terrain")
    var detail_seed = GenesisSeed.derive_noise_seed(seed_value, "detail")
    var moisture_seed = GenesisSeed.derive_noise_seed(seed_value, "moisture")
    var vegetation_seed: int = GenesisSeed.derive_seed(seed_value, "vegetation")

    if (
        terrain_seed == null
        or detail_seed == null
        or moisture_seed == null
        or vegetation_seed == GenesisSeed.INVALID_SEED
    ):
        push_error("WorldGenerator could not derive valid independent seeds.")
        return {}

    var terrain_noise := FastNoiseLite.new()
    terrain_noise.seed = int(terrain_seed)
    terrain_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    terrain_noise.frequency = 0.012
    terrain_noise.fractal_octaves = 5
    terrain_noise.fractal_lacunarity = 2.0
    terrain_noise.fractal_gain = 0.48

    var detail_noise := FastNoiseLite.new()
    detail_noise.seed = int(detail_seed)
    detail_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    detail_noise.frequency = 0.045
    detail_noise.fractal_octaves = 3

    var moisture_noise := FastNoiseLite.new()
    moisture_noise.seed = int(moisture_seed)
    moisture_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    moisture_noise.frequency = 0.009
    moisture_noise.fractal_octaves = 3

    var hydro := _calculate_hydrology(spatial, terrain_noise, detail_noise)

    # Shared final surface: terrain, river bed and environment use identical
    # carved elevations. Base elevations remain available to legacy analysis.
    var side: int = int(hydro["side"])
    var surface_elevation_m := PackedFloat32Array()
    surface_elevation_m.resize(side * side)
    for z in range(side):
        for x in range(side):
            var index := z * side + x
            surface_elevation_m[index] = _carved_vertex_height(x, z, hydro)

    var environment_config: Dictionary = config.get("environment", {})
    var environment_data: Dictionary = GenesisEnvironment.initialize(
        spatial, surface_elevation_m, environment_config
    )
    if not bool(environment_data.get("ok", false)):
        push_error(
            "WorldGenerator could not initialize environment: "
            + str(environment_data.get("error", "UNKNOWN_ERROR"))
        )
        return {}

    var terrain_analysis: Dictionary = GenesisTerrain.analyze(
        spatial, hydro["heights"]
    )
    if not bool(terrain_analysis.get("ok", false)):
        push_error("WorldGenerator could not analyze terrain gradients.")
        return {}

    var terrain_mesh := _build_terrain_mesh(
        spatial, terrain_noise, detail_noise, moisture_noise,
        hydro, surface_elevation_m
    )

    var terrain_instance := MeshInstance3D.new()
    terrain_instance.name = "ErodedTerrain"
    terrain_instance.mesh = terrain_mesh
    var terrain_material := StandardMaterial3D.new()
    terrain_material.vertex_color_use_as_albedo = true
    terrain_material.roughness = 0.96
    terrain_material.cull_mode = BaseMaterial3D.CULL_DISABLED
    terrain_instance.material_override = terrain_material
    parent.add_child(terrain_instance)

    var body := StaticBody3D.new()
    body.name = "TerrainCollision"
    var collision := CollisionShape3D.new()
    collision.shape = terrain_mesh.create_trimesh_shape()
    body.add_child(collision)
    parent.add_child(body)

    var river_cells := _create_river_network(
        parent, spatial, hydro, surface_elevation_m
    )
    var capture_generation_data := bool(
        config.get("capture_generation_data", false)
    )

    var vegetation_data := _populate_trees(
        parent, spatial, vegetation_attempts, vegetation_seed,
        terrain_noise, detail_noise, moisture_noise, hydro,
        terrain_analysis, capture_generation_data
    )

    var result := {
        "tree_count": vegetation_data["tree_count"],
        "river_cells": river_cells,
        "terrain_vertices": (resolution + 1) * (resolution + 1),
        "terrain_triangles": resolution * resolution * 2,
        "drainage_threshold": hydro["threshold"],
        "environment": environment_data
    }

    if capture_generation_data:
        result["vegetation_data"] = {
            "trunk_transforms": vegetation_data["trunk_transforms"],
            "canopy_transforms": vegetation_data["canopy_transforms"]
        }

    return result


static func _base_height(
    x: float,
    z: float,
    half: float,
    terrain_noise: FastNoiseLite,
    detail_noise: FastNoiseLite
) -> float:
    var broad := terrain_noise.get_noise_2d(x, z)
    var detail := detail_noise.get_noise_2d(x, z)
    var normalized_edge := maxf(absf(x), absf(z)) / maxf(half, 0.001)
    return broad * 8.5 + detail * 1.0 + normalized_edge * 1.35


static func _calculate_hydrology(
    spatial: GenesisSpatial,
    terrain_noise: FastNoiseLite,
    detail_noise: FastNoiseLite
) -> Dictionary:
    var resolution: int = spatial.cells_xz.x
    var side := resolution + 1
    var count := side * side
    var half := spatial.world_size_xz_m.x * 0.5

    var heights := PackedFloat32Array()
    var accumulation := PackedFloat32Array()
    var downstream := PackedInt32Array()
    heights.resize(count)
    accumulation.resize(count)
    downstream.resize(count)

    for z in range(side):
        for x in range(side):
            var world_position: Vector2 = spatial.vertex_to_world(Vector2i(x, z))
            var wx := world_position.x
            var wz := world_position.y
            var idx := z * side + x
            heights[idx] = _base_height(wx, wz, half, terrain_noise, detail_noise)
            accumulation[idx] = 1.0
            downstream[idx] = -1

    # D8: each cell chooses its steepest lower neighbor.
    for z in range(side):
        for x in range(side):
            var idx := z * side + x
            var best_height := heights[idx]
            var best_index := -1
            for oz in range(-1, 2):
                for ox in range(-1, 2):
                    if ox == 0 and oz == 0:
                        continue
                    var nx := x + ox
                    var nz := z + oz
                    if nx < 0 or nx >= side or nz < 0 or nz >= side:
                        continue
                    var nidx := nz * side + nx
                    if heights[nidx] < best_height:
                        best_height = heights[nidx]
                        best_index = nidx
            downstream[idx] = best_index

    var order: Array[int] = []
    order.resize(count)
    for i in range(count):
        order[i] = i
    order.sort_custom(func(a: int, b: int) -> bool: return heights[a] > heights[b])

    for idx in order:
        var target := downstream[idx]
        if target >= 0:
            accumulation[target] += accumulation[idx]

    var threshold := maxf(MIN_DRAINAGE_THRESHOLD, float(count) * 0.0010)
    var river_mask := PackedByteArray()
    river_mask.resize(count)
    var river_count := 0
    for i in range(count):
        if accumulation[i] >= threshold and downstream[i] >= 0:
            river_mask[i] = 1
            river_count += 1

    return {
        "side": side,
        "heights": heights,
        "accumulation": accumulation,
        "downstream": downstream,
        "river_mask": river_mask,
        "threshold": threshold,
        "river_count": river_count
    }


static func _river_strength_at_vertex(x: int, z: int, hydro: Dictionary) -> float:
    var side: int = int(hydro["side"])
    var mask: PackedByteArray = hydro["river_mask"]
    var accum: PackedFloat32Array = hydro["accumulation"]
    var strongest := 0.0

    # Symmetric 3x3 influence avoids the directional carving bias in M002.
    for oz in range(-1, 2):
        for ox in range(-1, 2):
            var cx := x + ox
            var cz := z + oz
            if cx < 0 or cx >= side or cz < 0 or cz >= side:
                continue
            var idx := cz * side + cx
            if mask[idx] == 0:
                continue
            var distance := Vector2(float(ox), float(oz)).length()
            var flow_strength := clampf(accum[idx] / 80.0, 0.35, 1.0)
            var distance_falloff := clampf(1.0 - distance / 2.4, 0.0, 1.0)
            strongest = maxf(strongest, flow_strength * distance_falloff)
    return strongest


static func _carved_vertex_height(x: int, z: int, hydro: Dictionary) -> float:
    var side: int = int(hydro["side"])
    var heights: PackedFloat32Array = hydro["heights"]
    var idx := z * side + x
    return heights[idx] - CHANNEL_DEPTH * _river_strength_at_vertex(x, z, hydro)


static func _cell_bed_height(
    x: int,
    z: int,
    hydro: Dictionary,
    surface_elevation_m: PackedFloat32Array
) -> float:
    var side: int = int(hydro["side"])
    var h00 := surface_elevation_m[z * side + x]
    var h10 := surface_elevation_m[z * side + x + 1]
    var h01 := surface_elevation_m[(z + 1) * side + x]
    var h11 := surface_elevation_m[(z + 1) * side + x + 1]
    return (h00 + h10 + h01 + h11) * 0.25


static func _build_terrain_mesh(
    spatial: GenesisSpatial,
    terrain_noise: FastNoiseLite,
    detail_noise: FastNoiseLite,
    moisture_noise: FastNoiseLite,
    hydro: Dictionary,
    surface_elevation_m: PackedFloat32Array
) -> ArrayMesh:
    var resolution: int = spatial.cells_xz.x
    var side := resolution + 1
    var half := spatial.world_size_xz_m.x * 0.5

    var vertices := PackedVector3Array()
    var normals := PackedVector3Array()
    var colors := PackedColorArray()
    var indices := PackedInt32Array()
    vertices.resize(side * side)
    normals.resize(side * side)
    colors.resize(side * side)

    var heights: PackedFloat32Array = hydro["heights"]
    for z in range(side):
        for x in range(side):
            var idx := z * side + x
            var world_position: Vector2 = spatial.vertex_to_world(Vector2i(x, z))
            var wx := world_position.x
            var wz := world_position.y
            var original_h: float = heights[idx]
            var influence := _river_strength_at_vertex(x, z, hydro)
            vertices[idx] = Vector3(wx, surface_elevation_m[idx], wz)

            var moisture := moisture_noise.get_noise_2d(wx, wz)
            var color := Color(0.20, 0.31, 0.16)
            if original_h > 5.0:
                color = Color(0.36, 0.37, 0.34)
            elif influence > 0.12:
                color = Color(0.17, 0.25, 0.17)
            elif moisture > 0.25:
                color = Color(0.13, 0.29, 0.14)
            elif moisture < -0.35:
                color = Color(0.39, 0.36, 0.23)
            colors[idx] = color

    indices.resize(resolution * resolution * 6)
    var cursor := 0
    for z in range(resolution):
        for x in range(resolution):
            var a := z * side + x
            var b := a + 1
            var c := a + side
            var d := c + 1
            indices[cursor] = a
            indices[cursor + 1] = c
            indices[cursor + 2] = b
            indices[cursor + 3] = b
            indices[cursor + 4] = c
            indices[cursor + 5] = d
            cursor += 6

    for i in range(0, indices.size(), 3):
        var ia := indices[i]
        var ib := indices[i + 1]
        var ic := indices[i + 2]
        var face_normal := (vertices[ib] - vertices[ia]).cross(vertices[ic] - vertices[ia])
        normals[ia] += face_normal
        normals[ib] += face_normal
        normals[ic] += face_normal

    for i in range(normals.size()):
        normals[i] = normals[i].normalized()

    var arrays: Array = []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_NORMAL] = normals
    arrays[Mesh.ARRAY_COLOR] = colors
    arrays[Mesh.ARRAY_INDEX] = indices

    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    return mesh


static func _create_river_network(
    parent: Node3D,
    spatial: GenesisSpatial,
    hydro: Dictionary,
    surface_elevation_m: PackedFloat32Array
) -> int:
    var resolution: int = spatial.cells_xz.x
    var side: int = int(hydro["side"])
    var mask: PackedByteArray = hydro["river_mask"]
    var accumulation: PackedFloat32Array = hydro["accumulation"]
    var downstream: PackedInt32Array = hydro["downstream"]
    var cell_size: Vector2 = spatial.get_cell_size_xz_m()

    var vertices := PackedVector3Array()
    var normals := PackedVector3Array()
    var indices := PackedInt32Array()
    var emitted_segments := 0

    # Build one tapered quad per directed D8 edge. All heights come from the
    # same carved bed used by the terrain mesh, preventing hidden/floating water.
    for z in range(resolution):
        for x in range(resolution):
            var source := z * side + x
            if mask[source] == 0:
                continue
            var target: int = downstream[source]
            if target < 0 or mask[target] == 0:
                continue

            var tx := target % side
            var tz := int(target / side)
            var source_position: Vector2 = spatial.cell_to_world_center(Vector2i(x, z))
            var target_position: Vector2 = spatial.vertex_to_world(Vector2i(tx, tz))

            # Preserve M002.1: use the target cell center when it exists.
            if tx < resolution and tz < resolution:
                target_position = spatial.cell_to_world_center(Vector2i(tx, tz))

            var sx_world := source_position.x
            var sz_world := source_position.y
            var tx_world := target_position.x
            var tz_world := target_position.y

            var direction := Vector2(tx_world - sx_world, tz_world - sz_world)
            if direction.length_squared() < 0.0001:
                continue
            direction = direction.normalized()
            var perpendicular := Vector2(-direction.y, direction.x)

            var source_bed := _cell_bed_height(x, z, hydro, surface_elevation_m)
            var target_cell_x := clampi(tx, 0, resolution - 1)
            var target_cell_z := clampi(tz, 0, resolution - 1)
            var target_bed := _cell_bed_height(
                target_cell_x, target_cell_z, hydro, surface_elevation_m
            )
            var source_y := source_bed + WATER_CLEARANCE
            var target_y := target_bed + WATER_CLEARANCE

            var flow := maxf(float(accumulation[source]), float(accumulation[target]))
            var half_width := cell_size.x * clampf(0.055 + sqrt(flow) * 0.012, 0.075, 0.27)

            var side_vec := perpendicular * half_width
            var p0 := Vector3(sx_world + side_vec.x, source_y, sz_world + side_vec.y)
            var p1 := Vector3(sx_world - side_vec.x, source_y, sz_world - side_vec.y)
            var p2 := Vector3(tx_world + side_vec.x, target_y, tz_world + side_vec.y)
            var p3 := Vector3(tx_world - side_vec.x, target_y, tz_world - side_vec.y)

            var base := vertices.size()
            vertices.append_array(PackedVector3Array([p0, p1, p2, p3]))
            normals.append_array(PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]))
            indices.append_array(PackedInt32Array([
                base, base + 2, base + 1,
                base + 1, base + 2, base + 3
            ]))
            emitted_segments += 1

    if emitted_segments == 0:
        return 0

    var arrays: Array = []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_NORMAL] = normals
    arrays[Mesh.ARRAY_INDEX] = indices

    var river_mesh := ArrayMesh.new()
    river_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

    var water := MeshInstance3D.new()
    water.name = "ContinuousRiverNetwork"
    water.mesh = river_mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.035, 0.20, 0.31, 1.0)
    material.roughness = 0.12
    material.metallic = 0.04
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    water.material_override = material
    water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(water)
    return emitted_segments


static func _near_river(
    world_x: float,
    world_z: float,
    spatial: GenesisSpatial,
    hydro: Dictionary
) -> bool:
    var side: int = int(hydro["side"])
    var mask: PackedByteArray = hydro["river_mask"]
    var grid_position := spatial.world_to_vertex_floor(Vector2(world_x, world_z))
    if grid_position == GenesisSpatial.INVALID_INDEX:
        return false
    var gx := grid_position.x
    var gz := grid_position.y
    for oz in range(-1, 2):
        for ox in range(-1, 2):
            var cx := gx + ox
            var cz := gz + oz
            if cx < 0 or cx >= side or cz < 0 or cz >= side:
                continue
            if mask[cz * side + cx] == 1:
                return true
    return false


static func _sample_terrain_gradient(
    world_xz: Vector2,
    spatial: GenesisSpatial,
    analysis: Dictionary
) -> Vector2:
    if not spatial.contains_world_position(world_xz):
        return Vector2(INF, INF)

    var spacing: Vector2 = spatial.get_cell_size_xz_m()
    var local_position: Vector2 = world_xz - spatial.world_origin_xz_m

    var grid_x := clampf(
        local_position.x / spacing.x,
        0.0,
        float(spatial.cells_xz.x)
    )
    var grid_z := clampf(
        local_position.y / spacing.y,
        0.0,
        float(spatial.cells_xz.y)
    )

    var x0 := floori(grid_x)
    var z0 := floori(grid_z)
    var x1 := mini(x0 + 1, spatial.cells_xz.x)
    var z1 := mini(z0 + 1, spatial.cells_xz.y)

    var tx := grid_x - float(x0)
    var tz := grid_z - float(z0)
    var width := spatial.cells_xz.x + 1

    var gradient_x: PackedFloat32Array = analysis["gradient_x"]
    var gradient_z: PackedFloat32Array = analysis["gradient_z"]

    var i00 := z0 * width + x0
    var i10 := z0 * width + x1
    var i01 := z1 * width + x0
    var i11 := z1 * width + x1

    var gx0 := lerpf(gradient_x[i00], gradient_x[i10], tx)
    var gx1 := lerpf(gradient_x[i01], gradient_x[i11], tx)
    var gz0 := lerpf(gradient_z[i00], gradient_z[i10], tx)
    var gz1 := lerpf(gradient_z[i01], gradient_z[i11], tx)

    return Vector2(
        lerpf(gx0, gx1, tz),
        lerpf(gz0, gz1, tz)
    )


static func _populate_trees(
    parent: Node3D,
    spatial: GenesisSpatial,
    attempts: int,
    seed_value: int,
    terrain_noise: FastNoiseLite,
    detail_noise: FastNoiseLite,
    moisture_noise: FastNoiseLite,
    hydro: Dictionary,
    terrain_analysis: Dictionary,
    capture_generation_data: bool
) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value

    var tree_meshes: Dictionary = GenesisTreeGenerator.build_meshes(seed_value)
    var trunk_mesh: Mesh = tree_meshes["trunk_and_branches"]
    var crown_mesh: Mesh = tree_meshes["foliage_clusters"]

    var trunk_material := StandardMaterial3D.new()
    trunk_material.albedo_color = Color(0.20, 0.12, 0.07)
    trunk_material.roughness = 1.0

    var crown_material := StandardMaterial3D.new()
    crown_material.albedo_color = Color(0.20, 0.38, 0.16)
    crown_material.vertex_color_use_as_albedo = true
    crown_material.roughness = 0.95
    # Leaf blades are single-sided geometry; render both sides without
    # duplicating every triangle in the shared foliage mesh.
    crown_material.cull_mode = BaseMaterial3D.CULL_DISABLED

    var positions: Array[Dictionary] = []
    var half := spatial.world_size_xz_m.x * 0.5
    var world_min: Vector2 = spatial.world_origin_xz_m
    var world_max: Vector2 = spatial.get_world_max_xz_m()

    for _i in range(attempts):
        var x := rng.randf_range(world_min.x, world_max.x)
        var z := rng.randf_range(world_min.y, world_max.y)
        if _near_river(x, z, spatial, hydro):
            continue

        var height := _base_height(x, z, half, terrain_noise, detail_noise)
        if height < -2.0 or height > 8.0:
            continue

        var gradient := _sample_terrain_gradient(
            Vector2(x, z), spatial, terrain_analysis
        )
        if gradient.length() > 1.45:
            continue

        var moisture := moisture_noise.get_noise_2d(x, z)
        var acceptance := 0.40 + moisture * 0.24
        if rng.randf() > acceptance:
            continue

        positions.append({
            "x": x,
            "z": z,
            "y": height,
            "scale": rng.randf_range(0.72, 1.35)
        })

    var trunk_multi := MultiMesh.new()
    trunk_multi.transform_format = MultiMesh.TRANSFORM_3D
    trunk_multi.mesh = trunk_mesh
    trunk_multi.instance_count = positions.size()

    var crown_multi := MultiMesh.new()
    crown_multi.transform_format = MultiMesh.TRANSFORM_3D
    crown_multi.mesh = crown_mesh
    crown_multi.instance_count = positions.size()

    var trunk_transforms: Array[Transform3D] = []
    var canopy_transforms: Array[Transform3D] = []

    for i in range(positions.size()):
        var item: Dictionary = positions[i]
        var scale_value: float = float(item["scale"])
        var ground := Vector3(float(item["x"]), float(item["y"]), float(item["z"]))
        var trunk_basis := Basis.from_scale(Vector3.ONE * scale_value)
        var trunk_transform := Transform3D(
            trunk_basis,
            ground + Vector3(0.0, 1.1 * scale_value, 0.0)
        )
        if capture_generation_data:
            trunk_transforms.append(trunk_transform)
        trunk_multi.set_instance_transform(i, trunk_transform)

        var crown_basis := Basis.from_scale(Vector3(1.35, 1.65, 1.35) * scale_value)
        var canopy_transform := Transform3D(
            crown_basis,
            ground + Vector3(0.0, 2.75 * scale_value, 0.0)
        )
        if capture_generation_data:
            canopy_transforms.append(canopy_transform)
        crown_multi.set_instance_transform(i, canopy_transform)

    var trunks := MultiMeshInstance3D.new()
    trunks.name = "TreeTrunks"
    trunks.multimesh = trunk_multi
    trunks.material_override = trunk_material
    parent.add_child(trunks)

    var crowns := MultiMeshInstance3D.new()
    crowns.name = "TreeCanopies"
    crowns.multimesh = crown_multi
    crowns.material_override = crown_material
    parent.add_child(crowns)

    var result := {"tree_count": positions.size()}

    if capture_generation_data:
        result["trunk_transforms"] = trunk_transforms
        result["canopy_transforms"] = canopy_transforms

    return result
