extends SceneTree

const GenesisTreeGenerator = preload("res://scripts/vegetation/genesis_tree_generator.gd")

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


func _surface_arrays(mesh: Mesh) -> Array:
	if mesh == null or mesh.get_surface_count() == 0:
		return []
	return mesh.surface_get_arrays(0)


func _mesh_signature(mesh: Mesh) -> int:
	var arrays := _surface_arrays(mesh)
	if arrays.is_empty():
		return 0
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices := PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX] != null:
		indices = arrays[Mesh.ARRAY_INDEX]
	return hash(vertices) ^ hash(indices)


func _mesh_equal(first: Mesh, second: Mesh) -> bool:
	if first == null or second == null:
		return false
	if first.get_surface_count() != second.get_surface_count():
		return false
	for surface in range(first.get_surface_count()):
		if first.surface_get_arrays(surface) != second.surface_get_arrays(surface):
			return false
	return true


func _all_normals_are_finite_and_unit(mesh: Mesh) -> bool:
	var arrays := _surface_arrays(mesh)
	if arrays.is_empty():
		return false
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	if vertices.is_empty() or vertices.size() != normals.size():
		return false
	for normal in normals:
		if not is_finite(normal.x) or not is_finite(normal.y) or not is_finite(normal.z):
			return false
		if normal.length() < 0.90 or normal.length() > 1.10:
			return false
	return true


func _wood_topology_report(mesh: Mesh) -> Dictionary:
	var arrays := _surface_arrays(mesh)
	if arrays.is_empty():
		return {"valid": false, "open_edges": -1, "non_manifold_edges": -1, "components": -1}
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if indices.is_empty() or indices.size() % 3 != 0:
		return {"valid": false, "open_edges": -1, "non_manifold_edges": -1, "components": -1}
	var edge_counts: Dictionary = {}
	var adjacency: Array[Array] = []
	adjacency.resize(vertices.size())
	for vertex_index in range(vertices.size()):
		adjacency[vertex_index] = []
	for triangle_start in range(0, indices.size(), 3):
		var triangle := [
			int(indices[triangle_start]),
			int(indices[triangle_start + 1]),
			int(indices[triangle_start + 2])
		]
		for edge_index in range(3):
			var first_index: int = triangle[edge_index]
			var second_index: int = triangle[(edge_index + 1) % 3]
			var low := mini(first_index, second_index)
			var high := maxi(first_index, second_index)
			var key := "%d:%d" % [low, high]
			edge_counts[key] = int(edge_counts.get(key, 0)) + 1
			adjacency[first_index].append(second_index)
			adjacency[second_index].append(first_index)
	var open_edges := 0
	var non_manifold_edges := 0
	var boundary_samples: Array[Dictionary] = []
	var boundary_min := Vector3(INF, INF, INF)
	var boundary_max := Vector3(-INF, -INF, -INF)
	var boundary_length_sum := 0.0
	for edge_key in edge_counts:
		var incidence: int = edge_counts[edge_key]
		if incidence == 1:
			open_edges += 1
			var pair: PackedStringArray = str(edge_key).split(":")
			var low := int(pair[0])
			var high := int(pair[1])
			var point_a: Vector3 = vertices[low]
			var point_b: Vector3 = vertices[high]
			boundary_min = boundary_min.min(point_a).min(point_b)
			boundary_max = boundary_max.max(point_a).max(point_b)
			boundary_length_sum += point_a.distance_to(point_b)
			if boundary_samples.size() < 24:
				boundary_samples.append({
					"a": [snappedf(point_a.x, 0.001), snappedf(point_a.y, 0.001), snappedf(point_a.z, 0.001)],
					"b": [snappedf(point_b.x, 0.001), snappedf(point_b.y, 0.001), snappedf(point_b.z, 0.001)]
				})
		elif incidence != 2:
			non_manifold_edges += 1
	var visited: Dictionary = {}
	var components := 0
	for vertex_index in range(vertices.size()):
		if visited.has(vertex_index) or adjacency[vertex_index].is_empty():
			continue
		components += 1
		visited[vertex_index] = true
		var pending: Array[int] = [vertex_index]
		while not pending.is_empty():
			var current: int = pending.pop_back()
			for neighbor in adjacency[current]:
				if not visited.has(neighbor):
					visited[neighbor] = true
					pending.append(neighbor)
	return {
		"valid": open_edges == 0 and non_manifold_edges == 0 and components == 1,
		"open_edges": open_edges,
		"non_manifold_edges": non_manifold_edges,
		"components": components,
		"vertex_count": vertices.size(),
		"triangle_count": indices.size() / 3,
		"boundary_bounds_min": [boundary_min.x, boundary_min.y, boundary_min.z] if open_edges > 0 else [],
		"boundary_bounds_max": [boundary_max.x, boundary_max.y, boundary_max.z] if open_edges > 0 else [],
		"boundary_mean_edge_length": boundary_length_sum / float(open_edges) if open_edges > 0 else 0.0,
		"boundary_samples": boundary_samples
	}


func _wood_component_report(mesh: Mesh, skeleton: Array) -> Array[Dictionary]:
	var arrays := _surface_arrays(mesh)
	var report: Array[Dictionary] = []
	if arrays.is_empty():
		return report
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var adjacency: Array[Array] = []
	adjacency.resize(vertices.size())
	for vertex_index in range(vertices.size()):
		adjacency[vertex_index] = []
	for triangle_start in range(0, indices.size(), 3):
		var a := int(indices[triangle_start])
		var b := int(indices[triangle_start + 1])
		var d := int(indices[triangle_start + 2])
		adjacency[a].append(b)
		adjacency[a].append(d)
		adjacency[b].append(a)
		adjacency[b].append(d)
		adjacency[d].append(a)
		adjacency[d].append(b)
	var visited: Dictionary = {}
	for vertex_index in range(vertices.size()):
		if visited.has(vertex_index) or adjacency[vertex_index].is_empty():
			continue
		var pending: Array[int] = [vertex_index]
		visited[vertex_index] = true
		var component_vertices: Array[int] = []
		var min_bound := Vector3(INF, INF, INF)
		var max_bound := Vector3(-INF, -INF, -INF)
		var centroid := Vector3.ZERO
		while not pending.is_empty():
			var current: int = pending.pop_back()
			component_vertices.append(current)
			centroid += vertices[current]
			min_bound = min_bound.min(vertices[current])
			max_bound = max_bound.max(vertices[current])
			for neighbor in adjacency[current]:
				if not visited.has(neighbor):
					visited[neighbor] = true
					pending.append(neighbor)
		centroid /= float(component_vertices.size())
		var nearest_segment := -1
		var nearest_surface_distance := INF
		for segment_index in range(skeleton.size()):
			var segment: Dictionary = skeleton[segment_index]
			var segment_start: Vector3 = segment["start"]
			var segment_finish: Vector3 = segment["finish"]
			var axis := segment_finish - segment_start
			var t := clampf((centroid - segment_start).dot(axis) / axis.length_squared(), 0.0, 1.0)
			var radius := lerpf(float(segment["start_radius"]), float(segment["end_radius"]), t)
			var surface_distance := centroid.distance_to(segment_start + axis * t) - radius
			if surface_distance < nearest_surface_distance:
				nearest_surface_distance = surface_distance
				nearest_segment = segment_index
		report.append({
			"vertex_count": component_vertices.size(),
			"centroid": [centroid.x, centroid.y, centroid.z],
			"bounds_min": [min_bound.x, min_bound.y, min_bound.z],
			"bounds_max": [max_bound.x, max_bound.y, max_bound.z],
			"nearest_segment": nearest_segment,
			"nearest_segment_parent": int(skeleton[nearest_segment].get("parent_index", -1)) if nearest_segment >= 0 else -1,
			"nearest_segment_start": [
				(skeleton[nearest_segment]["start"] as Vector3).x,
				(skeleton[nearest_segment]["start"] as Vector3).y,
				(skeleton[nearest_segment]["start"] as Vector3).z
			] if nearest_segment >= 0 else [],
			"nearest_segment_finish": [
				(skeleton[nearest_segment]["finish"] as Vector3).x,
				(skeleton[nearest_segment]["finish"] as Vector3).y,
				(skeleton[nearest_segment]["finish"] as Vector3).z
			] if nearest_segment >= 0 else [],
			"nearest_segment_surface_distance_m": nearest_surface_distance
		})
	report.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["vertex_count"]) > int(b["vertex_count"])
	)
	return report

func _wood_is_connected(mesh: Mesh) -> bool:
	var arrays := _surface_arrays(mesh)
	if arrays.is_empty():
		return false
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if vertices.is_empty() or indices.is_empty():
		return false
	var adjacency: Dictionary = {}
	for vertex_index in range(vertices.size()):
		adjacency[vertex_index] = []
	for triangle_start in range(0, indices.size(), 3):
		var triangle := [
			int(indices[triangle_start]),
			int(indices[triangle_start + 1]),
			int(indices[triangle_start + 2])
		]
		for edge_index in range(3):
			var first_index: int = triangle[edge_index]
			var second_index: int = triangle[(edge_index + 1) % 3]
			var first_neighbors: Array = adjacency[first_index]
			var second_neighbors: Array = adjacency[second_index]
			first_neighbors.append(second_index)
			second_neighbors.append(first_index)
	var visited: Dictionary = {0: true}
	var pending: Array[int] = [0]
	while not pending.is_empty():
		var current: int = pending.pop_back()
		for neighbor in adjacency[current]:
			if not visited.has(neighbor):
				visited[neighbor] = true
				pending.append(neighbor)
	return visited.size() == vertices.size()


func _run() -> void:
	# Keep at most two generated tree meshes alive at once. The implicit
	# surface is intentionally expensive; retaining three full generations
	# caused unnecessary peak memory pressure during deterministic checks.
	var build_started_usec := Time.get_ticks_usec()
	var first: Dictionary = GenesisTreeGenerator.build_meshes(20261128)
	print("WOOD_BENCHMARK_DEFAULT_FIRST_US: %d" % (Time.get_ticks_usec() - build_started_usec))
	var wood: Mesh = first.get("trunk_and_branches")
	var foliage: Mesh = first.get("foliage_clusters")
	var wood_arrays := _surface_arrays(wood)
	var foliage_arrays := _surface_arrays(foliage)
	var wood_vertices: PackedVector3Array = wood_arrays[Mesh.ARRAY_VERTEX] if not wood_arrays.is_empty() else PackedVector3Array()
	var wood_indices: PackedInt32Array = wood_arrays[Mesh.ARRAY_INDEX] if not wood_arrays.is_empty() else PackedInt32Array()
	var first_wood_signature := _mesh_signature(wood)
	var first_foliage_signature := _mesh_signature(foliage)
	var leaf_vertices: PackedVector3Array = foliage_arrays[Mesh.ARRAY_VERTEX] if not foliage_arrays.is_empty() else PackedVector3Array()

	_check(wood != null and foliage != null, "generator returns wood and foliage meshes")
	_check(wood != null and wood.get_surface_count() == 1, "continuous wood has one render surface")
	_check(foliage != null and foliage.get_surface_count() == 1, "organic canopy uses one render surface")
	_check(wood_vertices.size() > 100, "implicit wood surface contains generated vertices")
	_check(wood_indices.size() > wood_vertices.size(), "wood surface is indexed and shares welded vertices")
	var topology := _wood_topology_report(wood)
	print("WOOD_TOPOLOGY: %s" % JSON.stringify(topology))
	print("WOOD_COMPONENTS: %s" % JSON.stringify(_wood_component_report(wood, first.get("branch_skeleton", []))))
	print("WOOD_DIAGNOSTICS: %s" % JSON.stringify(first.get("wood_diagnostics", {})))
	_check(int(topology.get("open_edges", -1)) == 0 and int(topology.get("non_manifold_edges", -1)) == 0, "wood surface is a closed manifold with exactly two faces per edge")
	_check(int(topology.get("components", -1)) == 1, "trunk and branches form one connected mesh component")
	_check(leaf_vertices.size() > 100, "foliage contains organic volumetric canopy geometry")
	_check(_all_normals_are_finite_and_unit(wood), "wood normals are finite and normalized")
	_check(_all_normals_are_finite_and_unit(foliage), "canopy normals are finite and normalized")
	_check(int(first.get("branch_count", 0)) == 21, "branch skeleton contains trunk and 20 branch segments")
	_check(int(first.get("canopy_volume_count", 0)) == 9, "foliage uses nine overlapping organic canopy volumes")
	_check(str(first.get("foliage_representation", "")) == "DEFORMED_OVERLAPPING_ORGANIC_VOLUMES_V1", "foliage representation is explicit")
	_check(str(first.get("wood_generation", "")) == "SMOOTH_UNION_TETRAHEDRAL_ISOSURFACE_V6", "wood generation method is explicit")
	_check(bool(first.get("wood_is_single_surface", false)), "generator reports one continuous wood surface")

	build_started_usec = Time.get_ticks_usec()
	var repeated: Dictionary = GenesisTreeGenerator.build_meshes(20261128)
	print("WOOD_BENCHMARK_DEFAULT_REPEAT_US: %d" % (Time.get_ticks_usec() - build_started_usec))
	_check(_mesh_equal(wood, repeated.get("trunk_and_branches")), "same seed reproduces wood geometry")
	_check(_mesh_equal(foliage, repeated.get("foliage_clusters")), "same seed reproduces canopy geometry")

	# Release the two matching generations before building the alternate seed.
	wood = null
	foliage = null
	first.clear()
	repeated.clear()
	wood_arrays.clear()
	foliage_arrays.clear()
	wood_vertices = PackedVector3Array()
	wood_indices = PackedInt32Array()
	leaf_vertices = PackedVector3Array()
	await process_frame

	build_started_usec = Time.get_ticks_usec()
	var alternate: Dictionary = GenesisTreeGenerator.build_meshes(20261129)
	print("WOOD_BENCHMARK_DEFAULT_ALTERNATE_US: %d" % (Time.get_ticks_usec() - build_started_usec))
	_check(_mesh_signature(alternate.get("trunk_and_branches")) != first_wood_signature, "alternate seed changes wood geometry")
	_check(_mesh_signature(alternate.get("foliage_clusters")) != first_foliage_signature, "alternate seed changes foliage geometry")
	_check(int(alternate.get("branch_count", 0)) == 21, "alternate seed preserves branch hierarchy size")
	alternate.clear()
	await process_frame

	# Resolution sweep: find the coarsest grid that preserves one closed,
	# connected wood surface. Production default remains unchanged.
	for voxel_size_m in [0.045, 0.044, 0.043, 0.042, 0.041, 0.040]:
		build_started_usec = Time.get_ticks_usec()
		var refined: Dictionary = GenesisTreeGenerator.build_meshes(20261128, voxel_size_m)
		var elapsed_usec := Time.get_ticks_usec() - build_started_usec
		var refined_wood: Mesh = refined.get("trunk_and_branches")
		var label := str(voxel_size_m).replace(".", "_")
		print("WOOD_SWEEP_%s_US: %d" % [label, elapsed_usec])
		print("WOOD_SWEEP_%s_TOPOLOGY: %s" % [label, JSON.stringify(_wood_topology_report(refined_wood))])
		print("WOOD_SWEEP_%s_DIAGNOSTICS: %s" % [label, JSON.stringify(refined.get("wood_diagnostics", {}))])
		refined.clear()
		refined_wood = null
		await process_frame

	print("GENESIS TREE GENERATOR TESTS")
	print("Passed: %d | Failed: %d" % [passed, failed])
	quit(1 if failed > 0 else 0)
