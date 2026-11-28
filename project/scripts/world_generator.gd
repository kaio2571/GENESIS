extends RefCounted
class_name WorldGenerator

const CHANNEL_DEPTH: float = 1.65
const WATER_CLEARANCE: float = 0.16
const MIN_DRAINAGE_THRESHOLD: float = 13.0


static func generate(parent: Node3D, seed_value: int, config: Dictionary) -> Dictionary:
    var world_size: float = float(config.get("world_size", 256.0))
    var resolution: int = int(config.get("resolution", 128))
    var vegetation_attempts: int = int(config.get("vegetation_attempts", 4200))

    var terrain_noise := FastNoiseLite.new()
    terrain_noise.seed = seed_value
    terrain_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    terrain_noise.frequency = 0.012
    terrain_noise.fractal_octaves = 5
    terrain_noise.fractal_lacunarity = 2.0
    terrain_noise.fractal_gain = 0.48

    var detail_noise := FastNoiseLite.new()
    detail_noise.seed = seed_value + 104729
    detail_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    detail_noise.frequency = 0.045
    detail_noise.fractal_octaves = 3

    var moisture_noise := FastNoiseLite.new()
    moisture_noise.seed = seed_value + 7919
    moisture_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    moisture_noise.frequency = 0.009
    moisture_noise.fractal_octaves = 3

    var hydro := _calculate_hydrology(world_size, resolution, terrain_noise, detail_noise)
    var terrain_mesh := _build_terrain_mesh(
        world_size, resolution, terrain_noise, detail_noise, moisture_noise, hydro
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

    var river_cells := _create_river_network(parent, world_size, resolution, hydro)
    var tree_count := _populate_trees(
        parent, world_size, vegetation_attempts, seed_value,
        terrain_noise, detail_noise, moisture_noise, hydro
    )

    return {
        "tree_count": tree_count,
        "river_cells": river_cells,
        "terrain_vertices": (resolution + 1) * (resolution + 1),
        "terrain_triangles": resolution * resolution * 2,
        "drainage_threshold": hydro["threshold"]
    }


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
    world_size: float,
    resolution: int,
    terrain_noise: FastNoiseLite,
    detail_noise: FastNoiseLite
) -> Dictionary:
    var side := resolution + 1
    var count := side * side
    var half := world_size * 0.5
    var step := world_size / float(resolution)

    var heights := PackedFloat32Array()
    var accumulation := PackedFloat32Array()
    var downstream := PackedInt32Array()
    heights.resize(count)
    accumulation.resize(count)
    downstream.resize(count)

    for z in range(side):
        for x in range(side):
            var wx := -half + float(x) * step
            var wz := -half + float(z) * step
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


static func _cell_bed_height(x: int, z: int, hydro: Dictionary) -> float:
    var side: int = int(hydro["side"])
    var h00 := _carved_vertex_height(x, z, hydro)
    var h10 := _carved_vertex_height(x + 1, z, hydro)
    var h01 := _carved_vertex_height(x, z + 1, hydro)
    var h11 := _carved_vertex_height(x + 1, z + 1, hydro)
    return (h00 + h10 + h01 + h11) * 0.25


static func _build_terrain_mesh(
    world_size: float,
    resolution: int,
    terrain_noise: FastNoiseLite,
    detail_noise: FastNoiseLite,
    moisture_noise: FastNoiseLite,
    hydro: Dictionary
) -> ArrayMesh:
    var side := resolution + 1
    var half := world_size * 0.5
    var step := world_size / float(resolution)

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
            var wx := -half + float(x) * step
            var wz := -half + float(z) * step
            var original_h: float = heights[idx]
            var influence := _river_strength_at_vertex(x, z, hydro)
            var carved_h := original_h - CHANNEL_DEPTH * influence
            vertices[idx] = Vector3(wx, carved_h, wz)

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
    world_size: float,
    resolution: int,
    hydro: Dictionary
) -> int:
    var side: int = int(hydro["side"])
    var mask: PackedByteArray = hydro["river_mask"]
    var accumulation: PackedFloat32Array = hydro["accumulation"]
    var downstream: PackedInt32Array = hydro["downstream"]
    var half := world_size * 0.5
    var step := world_size / float(resolution)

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
            var sx_world := -half + (float(x) + 0.5) * step
            var sz_world := -half + (float(z) + 0.5) * step
            var tx_world := -half + float(tx) * step
            var tz_world := -half + float(tz) * step

            # The downstream grid node is a vertex; offset it to the center of
            # its containing cell when possible to keep a continuous channel.
            if tx < resolution and tz < resolution:
                tx_world = -half + (float(tx) + 0.5) * step
                tz_world = -half + (float(tz) + 0.5) * step

            var direction := Vector2(tx_world - sx_world, tz_world - sz_world)
            if direction.length_squared() < 0.0001:
                continue
            direction = direction.normalized()
            var perpendicular := Vector2(-direction.y, direction.x)

            var source_bed := _cell_bed_height(x, z, hydro)
            var target_cell_x := clampi(tx, 0, resolution - 1)
            var target_cell_z := clampi(tz, 0, resolution - 1)
            var target_bed := _cell_bed_height(target_cell_x, target_cell_z, hydro)
            var source_y := source_bed + WATER_CLEARANCE
            var target_y := target_bed + WATER_CLEARANCE

            var flow := maxf(float(accumulation[source]), float(accumulation[target]))
            var half_width := step * clampf(0.055 + sqrt(flow) * 0.012, 0.075, 0.27)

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
    world_size: float,
    resolution: int,
    hydro: Dictionary
) -> bool:
    var half := world_size * 0.5
    var side: int = int(hydro["side"])
    var mask: PackedByteArray = hydro["river_mask"]
    var step := world_size / float(resolution)
    var gx := int(floor((world_x + half) / step))
    var gz := int(floor((world_z + half) / step))
    for oz in range(-1, 2):
        for ox in range(-1, 2):
            var cx := gx + ox
            var cz := gz + oz
            if cx < 0 or cx >= side or cz < 0 or cz >= side:
                continue
            if mask[cz * side + cx] == 1:
                return true
    return false


static func _populate_trees(
    parent: Node3D,
    world_size: float,
    attempts: int,
    seed_value: int,
    terrain_noise: FastNoiseLite,
    detail_noise: FastNoiseLite,
    moisture_noise: FastNoiseLite,
    hydro: Dictionary
) -> int:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value

    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.13
    trunk_mesh.bottom_radius = 0.20
    trunk_mesh.height = 2.2
    trunk_mesh.radial_segments = 7
    var trunk_material := StandardMaterial3D.new()
    trunk_material.albedo_color = Color(0.20, 0.12, 0.07)
    trunk_material.roughness = 1.0
    trunk_mesh.material = trunk_material

    var crown_mesh := SphereMesh.new()
    crown_mesh.radius = 1.0
    crown_mesh.height = 2.0
    crown_mesh.radial_segments = 8
    crown_mesh.rings = 5
    var crown_material := StandardMaterial3D.new()
    crown_material.albedo_color = Color(0.12, 0.27, 0.11)
    crown_material.roughness = 0.95
    crown_mesh.material = crown_material

    var positions: Array[Dictionary] = []
    var half := world_size * 0.5
    var resolution := int(hydro["side"]) - 1

    for _i in range(attempts):
        var x := rng.randf_range(-half, half)
        var z := rng.randf_range(-half, half)
        if _near_river(x, z, world_size, resolution, hydro):
            continue

        var height := _base_height(x, z, half, terrain_noise, detail_noise)
        if height < -2.0 or height > 8.0:
            continue

        var dx := _base_height(x + 1.0, z, half, terrain_noise, detail_noise) - height
        var dz := _base_height(x, z + 1.0, half, terrain_noise, detail_noise) - height
        if Vector2(dx, dz).length() > 1.45:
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

    for i in range(positions.size()):
        var item: Dictionary = positions[i]
        var scale_value: float = float(item["scale"])
        var ground := Vector3(float(item["x"]), float(item["y"]), float(item["z"]))
        var trunk_basis := Basis.from_scale(Vector3.ONE * scale_value)
        trunk_multi.set_instance_transform(
            i, Transform3D(trunk_basis, ground + Vector3(0.0, 1.1 * scale_value, 0.0))
        )
        var crown_basis := Basis.from_scale(Vector3(1.35, 1.65, 1.35) * scale_value)
        crown_multi.set_instance_transform(
            i, Transform3D(crown_basis, ground + Vector3(0.0, 2.75 * scale_value, 0.0))
        )

    var trunks := MultiMeshInstance3D.new()
    trunks.name = "TreeTrunks"
    trunks.multimesh = trunk_multi
    parent.add_child(trunks)

    var crowns := MultiMeshInstance3D.new()
    crowns.name = "TreeCanopies"
    crowns.multimesh = crown_multi
    parent.add_child(crowns)

    return positions.size()
