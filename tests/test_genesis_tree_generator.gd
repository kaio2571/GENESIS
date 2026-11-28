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


func _mesh_vertices(mesh: Mesh) -> PackedVector3Array:
	if mesh == null or mesh.get_surface_count() == 0:
		return PackedVector3Array()
	var arrays: Array = mesh.surface_get_arrays(0)
	return arrays[Mesh.ARRAY_VERTEX]


func _mesh_equal(first: Mesh, second: Mesh) -> bool:
	if first == null or second == null:
		return false
	if first.get_surface_count() != second.get_surface_count():
		return false
	for surface in range(first.get_surface_count()):
		if first.surface_get_arrays(surface) != second.surface_get_arrays(surface):
			return false
	return true


func _run() -> void:
	var first: Dictionary = GenesisTreeGenerator.build_meshes(20261128)
	var repeated: Dictionary = GenesisTreeGenerator.build_meshes(20261128)
	var alternate: Dictionary = GenesisTreeGenerator.build_meshes(20261129)

	var trunk: Mesh = first.get("trunk_and_branches")
	var foliage: Mesh = first.get("foliage_clusters")
	var repeated_trunk: Mesh = repeated.get("trunk_and_branches")
	var repeated_foliage: Mesh = repeated.get("foliage_clusters")
	var alternate_foliage: Mesh = alternate.get("foliage_clusters")

	_check(trunk != null and foliage != null, "generator returns both tree mesh components")
	_check(trunk != null and trunk.get_surface_count() == 1, "branch structure has one render surface")
	_check(foliage != null and foliage.get_surface_count() == 1, "foliage clusters have one render surface")
	_check(_mesh_vertices(trunk).size() > 100, "branch geometry contains generated vertices")
	_check(_mesh_vertices(foliage).size() > 100, "foliage geometry contains generated vertices")
	_check(int(first.get("branch_count", 0)) == 21, "branch grammar reports expected structural segments")
	_check(int(first.get("foliage_cluster_count", 0)) == 13, "foliage grammar reports expected cluster count")
	_check(_mesh_equal(trunk, repeated_trunk), "same seed reproduces trunk and branch geometry")
	_check(_mesh_equal(foliage, repeated_foliage), "same seed reproduces foliage geometry")
	_check(not _mesh_equal(foliage, alternate_foliage), "alternate seed changes foliage geometry")

	print("GENESIS TREE GENERATOR TESTS")
	print("Passed: %d | Failed: %d" % [passed, failed])
	quit(1 if failed > 0 else 0)
