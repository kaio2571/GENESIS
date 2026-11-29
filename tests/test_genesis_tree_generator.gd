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


func _wood_is_closed_manifold(mesh: Mesh) -> bool:
	var arrays := _surface_arrays(mesh)
	if arrays.is_empty():
		return false
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if indices.is_empty() or indices.size() % 3 != 0:
		return false
	var edge_counts: Dictionary = {}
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
	for edge_key in edge_counts:
		if int(edge_counts[edge_key]) != 2:
			return false
	return true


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
	var first: Dictionary = GenesisTreeGenerator.build_meshes(20261128)
	var repeated: Dictionary = GenesisTreeGenerator.build_meshes(20261128)
	var alternate: Dictionary = GenesisTreeGenerator.build_meshes(20261129)

	var wood: Mesh = first.get("trunk_and_branches")
	var foliage: Mesh = first.get("foliage_clusters")
	var repeated_wood: Mesh = repeated.get("trunk_and_branches")
	var repeated_foliage: Mesh = repeated.get("foliage_clusters")
	var alternate_wood: Mesh = alternate.get("trunk_and_branches")
	var alternate_foliage: Mesh = alternate.get("foliage_clusters")

	var wood_arrays := _surface_arrays(wood)
	var foliage_arrays := _surface_arrays(foliage)
	var wood_vertices: PackedVector3Array = wood_arrays[Mesh.ARRAY_VERTEX] if not wood_arrays.is_empty() else PackedVector3Array()
	var wood_indices: PackedInt32Array = wood_arrays[Mesh.ARRAY_INDEX] if not wood_arrays.is_empty() else PackedInt32Array()
	var leaf_vertices: PackedVector3Array = foliage_arrays[Mesh.ARRAY_VERTEX] if not foliage_arrays.is_empty() else PackedVector3Array()

	_check(wood != null and foliage != null, "generator returns wood and foliage meshes")
	_check(wood != null and wood.get_surface_count() == 1, "continuous wood has one render surface")
	_check(foliage != null and foliage.get_surface_count() == 1, "leaf blades use one render surface")
	_check(wood_vertices.size() > 100, "implicit wood surface contains generated vertices")
	_check(wood_indices.size() > wood_vertices.size(), "wood surface is indexed and shares welded vertices")
	_check(_wood_is_closed_manifold(wood), "wood surface is a closed manifold with exactly two faces per edge")
	_check(_wood_is_connected(wood), "trunk and branches form one connected mesh component")
	_check(leaf_vertices.size() > 100, "foliage contains individual leaf-blade geometry")
	_check(_all_normals_are_finite_and_unit(wood), "wood normals are finite and normalized")
	_check(_all_normals_are_finite_and_unit(foliage), "leaf normals are finite and normalized")
	_check(int(first.get("branch_count", 0)) == 21, "branch skeleton contains trunk and 20 branch segments")
	_check(int(first.get("foliage_cluster_count", 0)) == 13, "foliage uses 13 deterministic distribution clusters")
	_check(int(first.get("leaf_count", 0)) == 130, "foliage contains 130 leaf blades")
	_check(str(first.get("wood_generation", "")) == "SMOOTH_UNION_TETRAHEDRAL_ISOSURFACE_V1", "wood generation method is explicit")
	_check(bool(first.get("wood_is_single_surface", false)), "generator reports one continuous wood surface")
	_check(_mesh_equal(wood, repeated_wood), "same seed reproduces wood geometry")
	_check(_mesh_equal(foliage, repeated_foliage), "same seed reproduces leaf geometry")
	_check(not _mesh_equal(wood, alternate_wood), "alternate seed changes branch geometry")
	_check(not _mesh_equal(foliage, alternate_foliage), "alternate seed changes leaf geometry")

	print("GENESIS TREE GENERATOR TESTS")
	print("Passed: %d | Failed: %d" % [passed, failed])
	quit(1 if failed > 0 else 0)
