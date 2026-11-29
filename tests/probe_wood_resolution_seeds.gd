extends SceneTree

const GenesisTreeGenerator = preload("res://scripts/vegetation/genesis_tree_generator.gd")
const SEEDS: Array[int] = [20261128, 20261129, 20261130, 20261131, 20261132]
const VOXEL_SIZES: Array[float] = [0.055, 0.045, 0.040]


func _initialize() -> void:
	call_deferred("_run")


func _topology(mesh: Mesh) -> Dictionary:
	if mesh == null or mesh.get_surface_count() == 0:
		return {"valid": false, "components": -1, "open_edges": -1, "non_manifold_edges": -1}
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if vertices.is_empty() or indices.is_empty() or indices.size() % 3 != 0:
		return {"valid": false, "components": -1, "open_edges": -1, "non_manifold_edges": -1}
	var edge_counts: Dictionary = {}
	var adjacency: Array[Array] = []
	adjacency.resize(vertices.size())
	for i in range(vertices.size()):
		adjacency[i] = []
	for i in range(0, indices.size(), 3):
		var tri := [int(indices[i]), int(indices[i + 1]), int(indices[i + 2])]
		for e in range(3):
			var a: int = tri[e]
			var b: int = tri[(e + 1) % 3]
			var key := "%d:%d" % [mini(a, b), maxi(a, b)]
			edge_counts[key] = int(edge_counts.get(key, 0)) + 1
			adjacency[a].append(b)
			adjacency[b].append(a)
	var open_edges := 0
	var non_manifold_edges := 0
	for count in edge_counts.values():
		if int(count) == 1:
			open_edges += 1
		elif int(count) != 2:
			non_manifold_edges += 1
	var visited := PackedByteArray()
	visited.resize(vertices.size())
	var components := 0
	for start in range(vertices.size()):
		if visited[start] != 0 or adjacency[start].is_empty():
			continue
		components += 1
		visited[start] = 1
		var pending: Array[int] = [start]
		while not pending.is_empty():
			var current: int = pending.pop_back()
			for neighbor in adjacency[current]:
				if visited[neighbor] == 0:
					visited[neighbor] = 1
					pending.append(neighbor)
	return {
		"valid": open_edges == 0 and non_manifold_edges == 0 and components == 1,
		"components": components,
		"open_edges": open_edges,
		"non_manifold_edges": non_manifold_edges,
		"vertices": vertices.size(),
		"triangles": indices.size() / 3
	}


func _run() -> void:
	print("WOOD_RESOLUTION_SEED_PROBE_V1")
	print("seed,voxel_m,elapsed_us,mesh_components,open_edges,non_manifold_edges,field_components_6,field_components_18,field_components_26,field_components_tetrahedral,exact_zero_samples,negative_samples,vertices,triangles,valid")
	var total := 0
	var valid_count := 0
	for seed_value in SEEDS:
		for voxel_size in VOXEL_SIZES:
			var started := Time.get_ticks_usec()
			var result: Dictionary = GenesisTreeGenerator.build_meshes(seed_value, voxel_size)
			var elapsed := Time.get_ticks_usec() - started
			var wood: Mesh = result.get("trunk_and_branches")
			var topology := _topology(wood)
			var diagnostics: Dictionary = result.get("wood_diagnostics", {})
			var field_connectivity: Dictionary = diagnostics.get("negative_field_connectivity", {})
			var tetra_connectivity: Dictionary = diagnostics.get("negative_tetrahedral_connectivity", {})
			var mesh_valid := bool(topology.get("valid", false))
			total += 1
			if mesh_valid:
				valid_count += 1
			print("%d,%.3f,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%s" % [
				seed_value, voxel_size, elapsed,
				int(topology.get("components", -1)),
				int(topology.get("open_edges", -1)),
				int(topology.get("non_manifold_edges", -1)),
				int(field_connectivity.get("components_6_connected", -1)),
				int(field_connectivity.get("components_18_connected", -1)),
				int(field_connectivity.get("components_26_connected", -1)),
				int(tetra_connectivity.get("components", -1)),
				int(diagnostics.get("exact_zero_samples", -1)),
				int(field_connectivity.get("negative_sample_count", -1)),
				int(topology.get("vertices", 0)),
				int(topology.get("triangles", 0)),
				str(mesh_valid)
			])
			print("FIELD_CONNECTIVITY_%d_%.3f: %s" % [seed_value, voxel_size, JSON.stringify(field_connectivity)])
			print("TETRA_CONNECTIVITY_%d_%.3f: %s" % [seed_value, voxel_size, JSON.stringify(tetra_connectivity)])
			print("WOOD_COUNTERS_%d_%.3f: %s" % [seed_value, voxel_size, JSON.stringify({
				"candidate_triangles": diagnostics.get("candidate_triangles", -1),
				"emitted_triangles": diagnostics.get("emitted_triangles", -1),
				"degenerate_area_rejections": diagnostics.get("degenerate_area_rejections", -1),
				"duplicate_index_rejections": diagnostics.get("duplicate_index_rejections", -1),
				"near_equal_interpolation_edges": diagnostics.get("near_equal_interpolation_edges", -1),
				"intersection_cache_hits": diagnostics.get("intersection_cache_hits", -1),
				"intersection_cache_misses": diagnostics.get("intersection_cache_misses", -1)
			})])
			result.clear()
			wood = null
			await process_frame
	print("SUMMARY: %d/%d topologically valid meshes" % [valid_count, total])
	quit(0 if valid_count == total else 1)
