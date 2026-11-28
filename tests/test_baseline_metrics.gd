extends SceneTree

const WorldGenerator = preload("res://scripts/world_generator.gd")
const GenesisSpatial = preload("res://scripts/core/genesis_spatial.gd")
const GenesisSeed = preload("res://scripts/core/genesis_seed.gd")

const MASTER_SEED := 20261128
const ALTERNATE_SEED := 20261129
const WORLD_SIZE := 256.0
const RESOLUTION := 128
const VEGETATION_ATTEMPTS := 4200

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

    var started := Time.get_ticks_usec()
    var metrics: Dictionary = WorldGenerator.generate(
        parent,
        seed_value,
        {
            "world_size": WORLD_SIZE,
            "resolution": RESOLUTION,
            "vegetation_attempts": VEGETATION_ATTEMPTS,
            "capture_generation_data": true,
            "spatial": spatial
        }
    )
    var elapsed := Time.get_ticks_usec() - started

    return {
        "root": parent,
        "metrics": metrics,
        "elapsed_us": elapsed
    }


func _fingerprint(value: Variant) -> String:
    var context := HashingContext.new()
    if context.start(HashingContext.HASH_SHA256) != OK:
        return ""

    if context.update(var_to_bytes(value)) != OK:
        return ""

    return context.finish().hex_encode()


func _mesh_fingerprint(mesh: Mesh) -> String:
    if mesh == null:
        return ""

    var surfaces: Array = []
    for index in range(mesh.get_surface_count()):
        surfaces.append(mesh.surface_get_arrays(index))

    return _fingerprint(surfaces)


func _tree_fingerprint(transforms: Array) -> String:
    if transforms.is_empty():
        return ""

    return _fingerprint(transforms)


func _cleanup(nodes: Array) -> void:
    for node in nodes:
        if is_instance_valid(node):
            node.free()


func _finish() -> void:
    print("PEC_WORLD_TESTS: passed=%d failed=%d" % [passed, failed])
    quit(1 if failed > 0 else 0)


func _run() -> void:
    var first := _generate(MASTER_SEED)
    var second := _generate(MASTER_SEED)
    var alternate := _generate(ALTERNATE_SEED)

    var a: Node3D = first["root"]
    var b: Node3D = second["root"]
    var c: Node3D = alternate["root"]

    var metrics: Dictionary = first["metrics"]
    var repeated: Dictionary = second["metrics"]
    var changed: Dictionary = alternate["metrics"]

    _check(not metrics.is_empty(), "reference generation succeeds")
    _check(not repeated.is_empty(), "repeated generation succeeds")
    _check(not changed.is_empty(), "alternate generation succeeds")

    if metrics.is_empty() or repeated.is_empty() or changed.is_empty():
        _cleanup([a, b, c])
        _finish()
        return

    _check(metrics["terrain_vertices"] == 16641, "terrain vertex count")
    _check(metrics["terrain_triangles"] == 32768, "terrain triangle count")
    _check(metrics["tree_count"] > 0, "trees generated")
    _check(metrics["river_cells"] > 0, "river cells generated")

    for key in [
        "tree_count",
        "river_cells",
        "terrain_vertices",
        "terrain_triangles",
        "drainage_threshold"
    ]:
        _check(
            metrics[key] == repeated[key],
            "same seed reproduces metric: " + key
        )

    var terrain_a := a.get_node_or_null("ErodedTerrain") as MeshInstance3D
    var terrain_b := b.get_node_or_null("ErodedTerrain") as MeshInstance3D
    var terrain_c := c.get_node_or_null("ErodedTerrain") as MeshInstance3D

    var river_a := a.get_node_or_null("ContinuousRiverNetwork") as MeshInstance3D
    var river_b := b.get_node_or_null("ContinuousRiverNetwork") as MeshInstance3D
    var river_c := c.get_node_or_null("ContinuousRiverNetwork") as MeshInstance3D

    var trunks_a := a.get_node_or_null("TreeTrunks") as MultiMeshInstance3D
    var trunks_b := b.get_node_or_null("TreeTrunks") as MultiMeshInstance3D
    var trunks_c := c.get_node_or_null("TreeTrunks") as MultiMeshInstance3D

    var crowns_a := a.get_node_or_null("TreeCanopies") as MultiMeshInstance3D
    var crowns_b := b.get_node_or_null("TreeCanopies") as MultiMeshInstance3D
    var crowns_c := c.get_node_or_null("TreeCanopies") as MultiMeshInstance3D

    _check(
        terrain_a != null and terrain_b != null and terrain_c != null,
        "terrain nodes exist"
    )
    _check(
        river_a != null and river_b != null and river_c != null,
        "river nodes exist"
    )
    _check(
        trunks_a != null and trunks_b != null and trunks_c != null,
        "tree trunk nodes exist"
    )
    _check(
        crowns_a != null and crowns_b != null and crowns_c != null,
        "tree canopy nodes exist"
    )

    var terrain_fp := ""
    var river_fp := ""
    var trunk_fp := ""
    var canopy_fp := ""
    var river_vertices := 0

    if terrain_a != null and terrain_b != null and terrain_c != null:
        terrain_fp = _mesh_fingerprint(terrain_a.mesh)
        _check(terrain_fp != "", "terrain fingerprint generated")
        _check(
            terrain_fp == _mesh_fingerprint(terrain_b.mesh),
            "terrain deterministic for same seed"
        )
        _check(
            terrain_fp != _mesh_fingerprint(terrain_c.mesh),
            "terrain changes with alternate seed"
        )

    if river_a != null and river_b != null and river_c != null:
        river_fp = _mesh_fingerprint(river_a.mesh)
        _check(river_fp != "", "river fingerprint generated")
        _check(
            river_fp == _mesh_fingerprint(river_b.mesh),
            "river deterministic for same seed"
        )
        _check(
            river_fp != _mesh_fingerprint(river_c.mesh),
            "river changes with alternate seed"
        )

        if river_a.mesh.get_surface_count() > 0:
            var arrays := river_a.mesh.surface_get_arrays(0)
            river_vertices = arrays[Mesh.ARRAY_VERTEX].size()

    var vegetation_a: Dictionary = metrics.get("vegetation_data", {})
    var vegetation_b: Dictionary = repeated.get("vegetation_data", {})
    var vegetation_c: Dictionary = changed.get("vegetation_data", {})

    var trunk_data: Array = vegetation_a.get("trunk_transforms", [])
    var canopy_data: Array = vegetation_a.get("canopy_transforms", [])

    var trunk_data_b: Array = vegetation_b.get("trunk_transforms", [])
    var canopy_data_b: Array = vegetation_b.get("canopy_transforms", [])

    var trunk_data_c: Array = vegetation_c.get("trunk_transforms", [])
    var canopy_data_c: Array = vegetation_c.get("canopy_transforms", [])

    _check(
        trunk_data.size() == metrics["tree_count"],
        "trunk data count matches tree count"
    )
    _check(
        canopy_data.size() == metrics["tree_count"],
        "canopy data count matches tree count"
    )

    trunk_fp = _tree_fingerprint(trunk_data)
    canopy_fp = _tree_fingerprint(canopy_data)

    _check(trunk_fp != "", "tree trunk fingerprint generated")
    _check(canopy_fp != "", "tree canopy fingerprint generated")
    _check(trunk_fp != canopy_fp, "trunk and canopy transforms are distinct")

    _check(
        trunk_fp == _tree_fingerprint(trunk_data_b),
        "tree trunks deterministic for same seed"
    )
    _check(
        canopy_fp == _tree_fingerprint(canopy_data_b),
        "tree canopies deterministic for same seed"
    )
    _check(
        trunk_fp != _tree_fingerprint(trunk_data_c),
        "tree trunks change with alternate seed"
    )
    _check(
        canopy_fp != _tree_fingerprint(canopy_data_c),
        "tree canopies change with alternate seed"
    )

    var baseline := {
        "schema": "GENESIS_BASELINE_V1",
        "seed_algorithm": GenesisSeed.ALGORITHM_VERSION,
        "master_seed": MASTER_SEED,
        "alternate_seed": ALTERNATE_SEED,
        "configuration": {
            "world_size_m": WORLD_SIZE,
            "resolution": RESOLUTION,
            "vegetation_attempts": VEGETATION_ATTEMPTS
        },
        "metrics": {
            "tree_count": metrics["tree_count"],
            "river_cells": metrics["river_cells"],
            "terrain_vertices": metrics["terrain_vertices"],
            "terrain_triangles": metrics["terrain_triangles"],
            "river_mesh_vertices": river_vertices,
            "drainage_threshold": metrics["drainage_threshold"]
        },
        "fingerprints": {
            "terrain_sha256": terrain_fp,
            "river_sha256": river_fp,
            "tree_trunks_sha256": trunk_fp,
            "tree_canopies_sha256": canopy_fp
        },
        "generation_time_us": first["elapsed_us"],
        "repeat_generation_time_us": second["elapsed_us"]
    }

    _cleanup([a, b, c])
    print("PEC_BASELINE_JSON:" + JSON.stringify(baseline))
    _finish()
