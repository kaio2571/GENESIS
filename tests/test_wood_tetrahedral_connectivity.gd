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


func _empty_cube_field() -> PackedFloat32Array:
	var field := PackedFloat32Array()
	field.resize(8)
	for index in range(field.size()):
		field[index] = 1.0
	return field


func _set_cube_corner(field: PackedFloat32Array, corner: int, value: float) -> void:
	var coordinates := [
		Vector3i(0, 0, 0),
		Vector3i(1, 0, 0),
		Vector3i(1, 1, 0),
		Vector3i(0, 1, 0),
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 1),
		Vector3i(1, 1, 1),
		Vector3i(0, 1, 1)
	]
	var point: Vector3i = coordinates[corner]
	var index := (point.z * 2 + point.y) * 2 + point.x
	field[index] = value


func _run() -> void:
	# 26-neighbor connectivity says these opposite cube corners touch.
	# The selected tetrahedralization does not contain edge (1, 7).
	var diagonal_only := _empty_cube_field()
	_set_cube_corner(diagonal_only, 1, -1.0)
	_set_cube_corner(diagonal_only, 7, -1.0)
	var diagonal_voxel_report := GenesisTreeGenerator._negative_field_connectivity(
		diagonal_only, 2, 2, 2
	)
	var diagonal_tetra_report := GenesisTreeGenerator._negative_tetrahedral_connectivity(
		diagonal_only, 2, 2, 2
	)
	_check(int(diagonal_voxel_report["components_26_connected"]) == 1,
		"26-neighbor voxel connectivity sees diagonal-only contact")
	_check(int(diagonal_tetra_report["components"]) == 2,
		"tetrahedral connectivity rejects a diagonal pair without a tetra edge")

	# The body diagonal (0, 6) is an actual edge in the six-tetrahedra split.
	var tetra_edge := _empty_cube_field()
	_set_cube_corner(tetra_edge, 0, -1.0)
	_set_cube_corner(tetra_edge, 6, -1.0)
	var edge_report := GenesisTreeGenerator._negative_tetrahedral_connectivity(
		tetra_edge, 2, 2, 2
	)
	_check(int(edge_report["components"]) == 1,
		"negative samples sharing a tetrahedral edge are connected")

	# A single tetrahedron's four negative vertices form one connected region.
	var tetra_volume := _empty_cube_field()
	for corner in [0, 5, 1, 6]:
		_set_cube_corner(tetra_volume, corner, -1.0)
	var volume_report := GenesisTreeGenerator._negative_tetrahedral_connectivity(
		tetra_volume, 2, 2, 2
	)
	_check(int(volume_report["components"]) == 1,
		"negative vertices within one tetrahedron form one component")

	print("WOOD TETRAHEDRAL CONNECTIVITY TESTS")
	print("Passed: %d | Failed: %d" % [passed, failed])
	quit(1 if failed > 0 else 0)
