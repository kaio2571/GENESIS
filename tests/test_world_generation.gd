extends SceneTree

const WorldGenerator = preload("res://scripts/world_generator.gd")
const GenesisSpatial = preload("res://scripts/core/genesis_spatial.gd")

var passed := 0
var failed := 0


func _initialize() -> void:
    call_deferred("_run")


func _check(condition: bool, description: String) -> void:
    if condition:
        passed += 1
    else:
        failed += 1
        printerr("FAIL: " + description)


func _generate(seed_value: int) -> Dictionary:
    var parent := Node3D.new()
    root.add_child(parent)

    var spatial = GenesisSpatial.new(
        Vector2(-128.0, -128.0),
        Vector2(256.0, 256.0),
        Vector2i(128, 128)
    )

    var result := WorldGenerator.generate(
        parent,
        seed_value,
        {
            "world_size": 256.0,
            "resolution": 128,
            "vegetation_attempts": 4200,
            "capture_generation_data": true,
            "spatial": spatial
        }
    )

    return {"root": parent, "result": result}


func _mesh_equal(first: Mesh, second: Mesh) -> bool:
    if first == null or second == null:
        return false

    if first.get_surface_count() != second.get_surface_count():
        return false

    for surface in range(first.get_surface_count()):
        var a: Array = first.surface_get_arrays(surface)
        var b: Array = second.surface_get_arrays(surface)

        if a.size() != b.size():
            return false

        for channel in range(a.size()):
            if a[channel] != b[channel]:
                return false

    return true


func _tree_transforms_equal(first: Array, second: Array) -> bool:
    if first.size() != second.size():
        return false

    for index in range(first.size()):
        if first[index] != second[index]:
            return false

    return true


func _run() -> void:
    var first := _generate(20261128)
    var second := _generate(20261128)
    var alternate := _generate(20261129)

    var a: Node3D = first["root"]
    var b: Node3D = second["root"]
    var c: Node3D = alternate["root"]

    var metrics: Dictionary = first["result"]
    var repeated: Dictionary = second["result"]
    var changed: Dictionary = alternate["result"]

    _check(not metrics.is_empty(), "reference world generation succeeds")
    _check(not repeated.is_empty(), "repeated world generation succeeds")
    _check(not changed.is_empty(), "alternate world generation succeeds")

    if metrics.is_empty() or repeated.is_empty() or changed.is_empty():
        _finish()
        return

    _check(metrics["terrain_vertices"] == 16641, "terrain vertex count")
    _check(metrics["terrain_triangles"] == 32768, "terrain triangle count")
    _check(metrics["tree_count"] > 0, "vegetation is generated")
    _check(metrics["river_cells"] > 0, "river network is generated")

    for key in ["tree_count", "river_cells", "terrain_vertices",
                "terrain_triangles", "drainage_threshold"]:
        _check(metrics[key] == repeated[key], "same seed reproduces metric: " + key)

    var terrain_a := a.get_node_or_null("ErodedTerrain") as MeshInstance3D
    var terrain_b := b.get_node_or_null("ErodedTerrain") as MeshInstance3D
    var terrain_c := c.get_node_or_null("ErodedTerrain") as MeshInstance3D

    var river_a := a.get_node_or_null("ContinuousRiverNetwork") as MeshInstance3D
    var river_b := b.get_node_or_null("ContinuousRiverNetwork") as MeshInstance3D
    var river_c := c.get_node_or_null("ContinuousRiverNetwork") as MeshInstance3D

    _check(terrain_a != null and terrain_b != null and terrain_c != null,
        "terrain nodes exist")
    _check(river_a != null and river_b != null and river_c != null,
        "river nodes exist")

    if terrain_a != null and terrain_b != null and terrain_c != null:
        _check(_mesh_equal(terrain_a.mesh, terrain_b.mesh),
            "same seed reproduces terrain mesh")
        _check(not _mesh_equal(terrain_a.mesh, terrain_c.mesh),
            "alternate seed changes terrain mesh")

    if river_a != null and river_b != null and river_c != null:
        _check(_mesh_equal(river_a.mesh, river_b.mesh),
            "same seed reproduces river mesh")

    var trunks_a := a.get_node_or_null("TreeTrunks") as MultiMeshInstance3D
    var trunks_b := b.get_node_or_null("TreeTrunks") as MultiMeshInstance3D
    var trunks_c := c.get_node_or_null("TreeTrunks") as MultiMeshInstance3D

    _check(trunks_a != null and trunks_b != null and trunks_c != null,
        "vegetation nodes exist")

    var vegetation_a: Dictionary = metrics.get("vegetation_data", {})
    var vegetation_b: Dictionary = repeated.get("vegetation_data", {})
    var vegetation_c: Dictionary = changed.get("vegetation_data", {})

    var trunks_data_a: Array = vegetation_a.get("trunk_transforms", [])
    var trunks_data_b: Array = vegetation_b.get("trunk_transforms", [])
    var trunks_data_c: Array = vegetation_c.get("trunk_transforms", [])

    var canopies_data_a: Array = vegetation_a.get("canopy_transforms", [])
    var canopies_data_b: Array = vegetation_b.get("canopy_transforms", [])
    var canopies_data_c: Array = vegetation_c.get("canopy_transforms", [])

    _check(_tree_transforms_equal(
        trunks_data_a, trunks_data_b
    ), "same seed reproduces tree trunk transforms")

    _check(not _tree_transforms_equal(
        trunks_data_a, trunks_data_c
    ), "alternate seed changes tree trunk transforms")

    _check(_tree_transforms_equal(
        canopies_data_a, canopies_data_b
    ), "same seed reproduces canopy transforms")

    _check(not _tree_transforms_equal(
        canopies_data_a, canopies_data_c
    ), "alternate seed changes canopy transforms")

    _check(
        _tree_transforms_equal(trunks_data_a, canopies_data_a) == false,
        "trunk and canopy transforms are distinct"
    )

    a.free()
    b.free()
    c.free()

    _finish()


func _finish() -> void:
    print("PEC_WORLD_TESTS: passed=%d failed=%d" % [passed, failed])
    quit(1 if failed > 0 else 0)
