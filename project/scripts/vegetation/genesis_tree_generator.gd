extends RefCounted
class_name GenesisTreeGenerator

const TREE_HEIGHT_M: float = 2.2
const BRANCH_COUNT: int = 5
const SECONDARY_BRANCHES_PER_PRIMARY: int = 2

static func build_meshes(seed_value: int = 1) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	var branch_tool := SurfaceTool.new()
	branch_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var foliage_tool := SurfaceTool.new()
	foliage_tool.begin(Mesh.PRIMITIVE_TRIANGLES)

	var branch_mesh := CylinderMesh.new()
	branch_mesh.top_radius = 0.035
	branch_mesh.bottom_radius = 0.105
	branch_mesh.height = 1.0
	branch_mesh.radial_segments = 6
	branch_mesh.rings = 1

	_append_segment(branch_tool, branch_mesh, Vector3(0.0, -1.1, 0.0), Vector3(0.0, 1.1, 0.0), 1.0)

	for branch_index in range(BRANCH_COUNT):
		var angle := TAU * float(branch_index) / float(BRANCH_COUNT)
		var radial := Vector3(cos(angle), 0.0, sin(angle))
		var start := Vector3(0.0, -0.10 + rng.randf_range(-0.08, 0.08), 0.0)
		var elbow := radial * rng.randf_range(0.48, 0.68) + Vector3(0.0, 0.62 + rng.randf_range(-0.12, 0.12), 0.0)
		var tip := radial * rng.randf_range(0.72, 0.98) + Vector3(0.0, 1.35 + rng.randf_range(-0.18, 0.18), 0.0)
		_append_segment(branch_tool, branch_mesh, start, elbow, 0.72)
		_append_segment(branch_tool, branch_mesh, elbow, tip, 0.48)

		for secondary_index in range(SECONDARY_BRANCHES_PER_PRIMARY):
			var side := -1.0 if secondary_index == 0 else 1.0
			var side_direction := Vector3(-radial.z, 0.0, radial.x) * side
			var secondary_start := elbow.lerp(tip, 0.28 + float(secondary_index) * 0.30)
			var secondary_tip := secondary_start + radial * rng.randf_range(0.16, 0.30) + side_direction * rng.randf_range(0.18, 0.34) + Vector3.UP * rng.randf_range(0.18, 0.36)
			_append_segment(branch_tool, branch_mesh, secondary_start, secondary_tip, 0.27)

	var leaf_mesh := SphereMesh.new()
	leaf_mesh.radius = 0.42
	leaf_mesh.height = 0.78
	leaf_mesh.radial_segments = 7
	leaf_mesh.rings = 4

	var cluster_count := 13
	for cluster_index in range(cluster_count):
		var angle := TAU * float(cluster_index) / float(cluster_count)
		var ring := 0.72 if cluster_index < 9 else 0.38
		var position := Vector3(cos(angle) * ring, rng.randf_range(-0.32, 0.34), sin(angle) * ring)
		if cluster_index >= 9:
			position.y += 0.38
		var scale := Vector3(
			rng.randf_range(0.72, 1.08),
			rng.randf_range(0.76, 1.18),
			rng.randf_range(0.72, 1.08)
		)
		var rotation := Basis.from_euler(Vector3(
			rng.randf_range(-0.18, 0.18),
			rng.randf_range(0.0, TAU),
			rng.randf_range(-0.18, 0.18)
		))
		foliage_tool.append_from(leaf_mesh, 0, Transform3D(rotation.scaled(scale), position))

	var branch_result := branch_tool.commit()
	var foliage_result := foliage_tool.commit()
	return {
		"trunk_and_branches": branch_result,
		"foliage_clusters": foliage_result,
		"branch_count": 1 + BRANCH_COUNT * (2 + SECONDARY_BRANCHES_PER_PRIMARY),
		"foliage_cluster_count": cluster_count
	}


static func _append_segment(
	tool: SurfaceTool,
	mesh: Mesh,
	start: Vector3,
	finish: Vector3,
	radius_scale: float
) -> void:
	var direction := finish - start
	var length := direction.length()
	if length <= 0.0001:
		return

	var y_axis := direction / length
	var reference := Vector3.FORWARD
	if absf(y_axis.dot(reference)) > 0.94:
		reference = Vector3.RIGHT
	var x_axis := reference.cross(y_axis).normalized()
	var z_axis := x_axis.cross(y_axis).normalized()
	var basis := Basis(x_axis, y_axis, z_axis)
	basis = basis.scaled(Vector3(radius_scale, length, radius_scale))
	tool.append_from(mesh, 0, Transform3D(basis, (start + finish) * 0.5))
