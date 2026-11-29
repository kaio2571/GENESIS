extends RefCounted
class_name GenesisOrganicCanopy

## Deterministic, game-oriented foliage canopy built from overlapping,
## organically deformed parametric volumes. This is a visual representation,
## not a botanical growth simulation.

const CANOPY_VOLUME_COUNT: int = 9
const LATITUDE_STEPS: int = 12
const LONGITUDE_STEPS: int = 18
const MIN_RADIUS_M: float = 0.28
const MAX_RADIUS_M: float = 0.43
const CROWN_CENTER := Vector3(0.0, 0.93, 0.0)

static func build_mesh(seed_value: int, skeleton: Array[Dictionary]) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ 0x4F1BBCDC
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centers := _build_centers(rng, skeleton)
	for volume_index in range(centers.size()):
		var center: Vector3 = centers[volume_index]
		var radii := Vector3(
			rng.randf_range(MIN_RADIUS_M, MAX_RADIUS_M),
			rng.randf_range(0.30, 0.48),
			rng.randf_range(MIN_RADIUS_M, MAX_RADIUS_M)
		)
		var phase := rng.randf_range(0.0, TAU)
		var tint := rng.randf_range(0.88, 1.12)
		_append_deformed_volume(tool, center, radii, phase, tint)
	tool.generate_normals()
	return tool.commit() as ArrayMesh


static func _build_centers(
	rng: RandomNumberGenerator,
	skeleton: Array[Dictionary]
) -> Array[Vector3]:
	var centers: Array[Vector3] = []
	centers.append(CROWN_CENTER)
	var parented_indices: Dictionary = {}
	for segment in skeleton:
		var parent_index := int(segment.get("parent_index", -1))
		if parent_index >= 0:
			parented_indices[parent_index] = true
	var candidate_tips: Array[Vector3] = []
	for segment_index in range(skeleton.size()):
		if not parented_indices.has(segment_index):
			candidate_tips.append(skeleton[segment_index]["finish"])
	candidate_tips.sort_custom(func(a: Vector3, b: Vector3) -> bool:
		return atan2(a.z, a.x) < atan2(b.z, b.x)
	)
	var usable := mini(candidate_tips.size(), CANOPY_VOLUME_COUNT - 1)
	for index in range(usable):
		var tip: Vector3 = candidate_tips[index]
		var jitter := Vector3(
			rng.randf_range(-0.10, 0.10),
			rng.randf_range(-0.08, 0.12),
			rng.randf_range(-0.10, 0.10)
		)
		centers.append(tip + jitter + Vector3.UP * 0.12)
	while centers.size() < CANOPY_VOLUME_COUNT:
		var angle := rng.randf_range(0.0, TAU)
		var radial := rng.randf_range(0.18, 0.48)
		centers.append(CROWN_CENTER + Vector3(cos(angle) * radial, rng.randf_range(-0.18, 0.28), sin(angle) * radial))
	return centers


static func _append_deformed_volume(
	tool: SurfaceTool,
	center: Vector3,
	radii: Vector3,
	phase: float,
	tint: float
) -> void:
	var points: Array[Vector3] = []
	for latitude in range(LATITUDE_STEPS + 1):
		var theta := PI * float(latitude) / float(LATITUDE_STEPS)
		for longitude in range(LONGITUDE_STEPS + 1):
			var phi := TAU * float(longitude) / float(LONGITUDE_STEPS)
			var direction := Vector3(
				sin(theta) * cos(phi),
				cos(theta),
				sin(theta) * sin(phi)
			)
			var broad := sin(phi * 3.0 + phase) * sin(theta * 2.0 + phase * 0.7)
			var medium := cos(phi * 5.0 - phase * 1.3) * sin(theta * 4.0 + phase)
			var fine := sin(phi * 7.0 + theta * 5.0 + phase * 2.0)
			var deformation := 1.0 + 0.105 * broad + 0.045 * medium + 0.018 * fine
			points.append(center + Vector3(
				direction.x * radii.x,
				direction.y * radii.y,
				direction.z * radii.z
			) * deformation)

	for latitude in range(LATITUDE_STEPS):
		for longitude in range(LONGITUDE_STEPS):
			var a := latitude * (LONGITUDE_STEPS + 1) + longitude
			var b := a + LONGITUDE_STEPS + 1
			var c := b + 1
			var d := a + 1
			var color_variation := 0.94 + 0.06 * sin(phase + float(latitude * 3 + longitude) * 0.31)
			var green := clampf(tint * color_variation, 0.72, 1.18)
			var color := Color(0.16 * green, 0.43 * green, 0.12 * green, 1.0)
			_emit_triangle(tool, points[a], points[c], points[b], color)
			_emit_triangle(tool, points[a], points[d], points[c], color)


static func _emit_triangle(
	tool: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	color: Color
) -> void:
	tool.set_color(color)
	tool.add_vertex(a)
	tool.set_color(color)
	tool.add_vertex(b)
	tool.set_color(color)
	tool.add_vertex(c)
