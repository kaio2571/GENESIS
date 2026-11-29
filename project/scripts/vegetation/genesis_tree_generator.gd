extends RefCounted
class_name GenesisTreeGenerator

const GenesisOrganicCanopy = preload("res://scripts/vegetation/genesis_organic_canopy.gd")

# Geometry is generated once per world and shared by MultiMesh instances.
# The wood surface is extracted from a smooth union of tapered branch capsules.
# This creates one continuous implicit surface instead of overlapping cylinders.

const BRANCH_COUNT: int = 5
const SECONDARY_BRANCHES_PER_PRIMARY: int = 2
const WOOD_VOXEL_SIZE_M: float = 0.055
const WOOD_BLEND_RADIUS_M: float = 0.075

const WOOD_BOUNDS_MIN := Vector3(-1.30, -1.25, -1.30)
const WOOD_BOUNDS_MAX := Vector3(1.30, 1.72, 1.30)

const CUBE_CORNERS: Array[Vector3] = [
	Vector3(0, 0, 0), Vector3(1, 0, 0),
	Vector3(1, 1, 0), Vector3(0, 1, 0),
	Vector3(0, 0, 1), Vector3(1, 0, 1),
	Vector3(1, 1, 1), Vector3(0, 1, 1)
]
const TETRAHEDRA = [
	[0, 5, 1, 6], [0, 1, 2, 6], [0, 2, 3, 6],
	[0, 3, 7, 6], [0, 7, 4, 6], [0, 4, 5, 6]
]


static func build_meshes(
	seed_value: int = 1,
	wood_voxel_size_m: float = WOOD_VOXEL_SIZE_M
) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	var skeleton := _build_skeleton(rng)
	var wood_diagnostics: Dictionary = {}
	var wood_mesh := _build_continuous_wood_mesh(skeleton, wood_diagnostics, wood_voxel_size_m)
	var foliage_mesh := GenesisOrganicCanopy.build_mesh(seed_value, skeleton)

	return {
		"trunk_and_branches": wood_mesh,
		"foliage_clusters": foliage_mesh,
		"branch_count": skeleton.size(),
		"branch_skeleton": skeleton,
		"foliage_cluster_count": GenesisOrganicCanopy.CANOPY_VOLUME_COUNT,
		"canopy_volume_count": GenesisOrganicCanopy.CANOPY_VOLUME_COUNT,
		"foliage_representation": "DEFORMED_OVERLAPPING_ORGANIC_VOLUMES_V1",
		"wood_generation": "SMOOTH_UNION_TETRAHEDRAL_ISOSURFACE_V6",
		"wood_is_single_surface": wood_mesh != null and wood_mesh.get_surface_count() == 1,
		"wood_diagnostics": wood_diagnostics
	}


static func _build_skeleton(rng: RandomNumberGenerator) -> Array[Dictionary]:
	var segments: Array[Dictionary] = []
	_add_segment(
		segments,
		Vector3(0.0, -1.0, 0.0),
		Vector3(0.0, 1.08, 0.0),
		0.120, 0.040, -1, 0.92, 0.0
	)

	for branch_index in range(BRANCH_COUNT):
		var angle := TAU * float(branch_index) / float(BRANCH_COUNT)
		var radial := Vector3(cos(angle), 0.0, sin(angle))
		var start_height := -0.22 + float(branch_index) * 0.16
		var start := Vector3(0.0, start_height, 0.0)
		var elbow := radial * rng.randf_range(0.42, 0.58) + Vector3(
			0.0, start_height + rng.randf_range(0.30, 0.43), 0.0
		)
		var tip := radial * rng.randf_range(0.78, 0.98) + Vector3(
			0.0, start_height + rng.randf_range(0.72, 0.90), 0.0
		)
		var primary_parent := _add_segment(
			segments, start, elbow, 0.080, 0.045, 0, 0.68, rng.randf_range(0.0, TAU)
		)
		var secondary_parent := _add_segment(
			segments, elbow, tip, 0.045, 0.032, primary_parent, 0.54, rng.randf_range(0.0, TAU)
		)

		for secondary_index in range(SECONDARY_BRANCHES_PER_PRIMARY):
			var side := -1.0 if secondary_index == 0 else 1.0
			var side_direction := Vector3(-radial.z, 0.0, radial.x) * side
			var secondary_start := elbow.lerp(tip, 0.32 + float(secondary_index) * 0.34)
			var secondary_tip := (
				secondary_start
				+ radial * rng.randf_range(0.14, 0.26)
				+ side_direction * rng.randf_range(0.16, 0.30)
				+ Vector3.UP * rng.randf_range(0.20, 0.34)
			)
			_add_segment(
				segments, secondary_start, secondary_tip, 0.040, 0.026,
				secondary_parent, 0.34, rng.randf_range(0.0, TAU)
			)

	return segments


static func _add_segment(
	segments: Array[Dictionary],
	start: Vector3,
	finish: Vector3,
	start_radius: float,
	end_radius: float,
	parent_index: int,
	stiffness: float,
	phase: float
) -> int:
	if start.distance_squared_to(finish) <= 0.000001:
		return -1
	segments.append({
		"start": start,
		"finish": finish,
		"start_radius": start_radius,
		"end_radius": end_radius,
		"parent_index": parent_index,
		"stiffness": stiffness,
		"phase": phase
	})
	return segments.size() - 1


static func _build_continuous_wood_mesh(
	segments: Array[Dictionary],
	diagnostics: Dictionary,
	voxel_size_m: float = WOOD_VOXEL_SIZE_M
) -> ArrayMesh:
	if not is_finite(voxel_size_m) or voxel_size_m <= 0.0:
		push_error("Wood voxel size must be finite and positive.")
		return null
	var dimensions := WOOD_BOUNDS_MAX - WOOD_BOUNDS_MIN
	var nx := int(ceil(dimensions.x / voxel_size_m)) + 1
	var ny := int(ceil(dimensions.y / voxel_size_m)) + 1
	var nz := int(ceil(dimensions.z / voxel_size_m)) + 1
	var spacing := Vector3(
		dimensions.x / float(nx - 1),
		dimensions.y / float(ny - 1),
		dimensions.z / float(nz - 1)
	)

	var field := PackedFloat32Array()
	field.resize(nx * ny * nz)
	var exact_zero_samples := 0
	var near_zero_samples := 0
	for z in range(nz):
		for y in range(ny):
			for x in range(nx):
				var point := WOOD_BOUNDS_MIN + Vector3(
					float(x) * spacing.x,
					float(y) * spacing.y,
					float(z) * spacing.z
				)
				var sample := _wood_distance(point, segments)
				field[_field_index(x, y, z, nx, ny)] = sample
				if sample == 0.0:
					exact_zero_samples += 1
				if absf(sample) <= 0.000001:
					near_zero_samples += 1

	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	var vertex_lookup: Dictionary = {}
	var intersection_cache: Dictionary = {}
	var counters := {
		"candidate_triangles": 0,
		"emitted_triangles": 0,
		"degenerate_area_rejections": 0,
		"duplicate_index_rejections": 0,
		"near_equal_interpolation_edges": 0,
		"intersection_cache_hits": 0,
		"intersection_cache_misses": 0
	}
	for z in range(nz - 1):
		for y in range(ny - 1):
			for x in range(nx - 1):
				var cube_positions: Array[Vector3] = []
				var cube_values := PackedFloat32Array()
				cube_values.resize(8)
				var cube_lattice_indices := PackedInt32Array()
				cube_lattice_indices.resize(8)
				for corner in range(8):
					var offset: Vector3 = CUBE_CORNERS[corner]
					var cx := x + int(offset.x)
					var cy := y + int(offset.y)
					var cz := z + int(offset.z)
					cube_positions.append(WOOD_BOUNDS_MIN + Vector3(
						float(cx) * spacing.x,
						float(cy) * spacing.y,
						float(cz) * spacing.z
					))
					var lattice_index := _field_index(cx, cy, cz, nx, ny)
					cube_values[corner] = field[lattice_index]
					cube_lattice_indices[corner] = lattice_index

				var cube_min := INF
				var cube_max := -INF
				for value in cube_values:
					cube_min = minf(cube_min, value)
					cube_max = maxf(cube_max, value)
				if cube_min > 0.0 or cube_max < 0.0:
					continue
				for tetra in TETRAHEDRA:
					_polygonize_tetra(
						vertices, indices, vertex_lookup, intersection_cache, counters,
						cube_positions, cube_values, cube_lattice_indices, tetra
					)

	var normals := PackedVector3Array()
	normals.resize(vertices.size())
	for triangle_start in range(0, indices.size(), 3):
		var a: Vector3 = vertices[indices[triangle_start]]
		var b: Vector3 = vertices[indices[triangle_start + 1]]
		var c: Vector3 = vertices[indices[triangle_start + 2]]
		var face_normal := (b - a).cross(c - a)
		if face_normal.length_squared() > 0.00000000000001:
			face_normal = face_normal.normalized()
			normals[indices[triangle_start]] += face_normal
			normals[indices[triangle_start + 1]] += face_normal
			normals[indices[triangle_start + 2]] += face_normal
	for vertex_index in range(normals.size()):
		normals[vertex_index] = normals[vertex_index].normalized()

	diagnostics.merge({
		"negative_field_connectivity": _negative_field_connectivity(field, nx, ny, nz),
		"negative_tetrahedral_connectivity": _negative_tetrahedral_connectivity(field, nx, ny, nz),
		"voxel_size_requested_m": voxel_size_m,
		"voxel_spacing_actual_m": [spacing.x, spacing.y, spacing.z],
		"grid_dimensions": [nx, ny, nz],
		"grid_sample_count": field.size(),
		"exact_zero_samples": exact_zero_samples,
		"near_zero_samples_1e-6": near_zero_samples,
		"intersection_cache_size": intersection_cache.size()
	}, true)
	diagnostics.merge(counters, true)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	if not indices.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _negative_field_connectivity(
	field: PackedFloat32Array,
	nx: int,
	ny: int,
	nz: int
) -> Dictionary:
	var result := {
		"negative_sample_count": _count_negative_samples(field)
	}
	for connectivity in [6, 18, 26]:
		var visited := PackedByteArray()
		visited.resize(field.size())
		var component_sizes: Array[int] = []
		var pending: Array[int] = []
		for start_index in range(field.size()):
			if visited[start_index] != 0 or field[start_index] >= 0.0:
				continue
			visited[start_index] = 1
			pending.append(start_index)
			var component_size := 0
			while not pending.is_empty():
				var current: int = pending.pop_back()
				component_size += 1
				var x := current % nx
				var yz := current / nx
				var y := yz % ny
				var z := yz / ny
				for dz in range(-1, 2):
					for dy in range(-1, 2):
						for dx in range(-1, 2):
							var manhattan := absi(dx) + absi(dy) + absi(dz)
							if manhattan == 0:
								continue
							if connectivity == 6 and manhattan != 1:
								continue
							if connectivity == 18 and manhattan > 2:
								continue
							var neighbor_x := x + dx
							var neighbor_y := y + dy
							var neighbor_z := z + dz
							if neighbor_x < 0 or neighbor_x >= nx:
								continue
							if neighbor_y < 0 or neighbor_y >= ny:
								continue
							if neighbor_z < 0 or neighbor_z >= nz:
								continue
							var neighbor := _field_index(neighbor_x, neighbor_y, neighbor_z, nx, ny)
							if visited[neighbor] == 0 and field[neighbor] < 0.0:
								visited[neighbor] = 1
								pending.append(neighbor)
			component_sizes.append(component_size)
		component_sizes.sort()
		result["components_%d_connected" % connectivity] = component_sizes.size()
		result["component_sample_counts_%d_connected" % connectivity] = component_sizes
	return result



static func _negative_tetrahedral_connectivity(
	field: PackedFloat32Array,
	nx: int,
	ny: int,
	nz: int
) -> Dictionary:
	# Use the exact tetrahedral edges consumed by polygonization. Voxel
	# 26-connectivity alone can incorrectly join corner-touching samples.
	var parent: Array[int] = []
	parent.resize(field.size())
	for index in range(parent.size()):
		parent[index] = index

	for z in range(nz - 1):
		for y in range(ny - 1):
			for x in range(nx - 1):
				var cube_indices := PackedInt32Array()
				cube_indices.resize(8)
				for corner in range(8):
					var offset: Vector3 = CUBE_CORNERS[corner]
					cube_indices[corner] = _field_index(
						x + int(offset.x), y + int(offset.y), z + int(offset.z), nx, ny
					)
				for tetra in TETRAHEDRA:
					var first_negative := -1
					for local_corner in tetra:
						var sample_index := int(cube_indices[int(local_corner)])
						if field[sample_index] >= 0.0:
							continue
						if first_negative < 0:
							first_negative = sample_index
						else:
							_union_negative_samples(parent, first_negative, sample_index)

	var sizes_by_root: Dictionary = {}
	var negative_count := 0
	for index in range(field.size()):
		if field[index] >= 0.0:
			continue
		negative_count += 1
		var root := _negative_sample_root(parent, index)
		sizes_by_root[root] = int(sizes_by_root.get(root, 0)) + 1
	var sizes: Array[int] = []
	for size in sizes_by_root.values():
		sizes.append(int(size))
	sizes.sort()
	return {
		"components": sizes.size(),
		"component_sample_counts": sizes,
		"negative_sample_count": negative_count
	}


static func _negative_sample_root(parent: Array[int], index: int) -> int:
	var root := index
	while parent[root] != root:
		root = parent[root]
	var current := index
	while parent[current] != current:
		var next_index := parent[current]
		parent[current] = root
		current = next_index
	return root


static func _union_negative_samples(parent: Array[int], first: int, second: int) -> void:
	var first_root := _negative_sample_root(parent, first)
	var second_root := _negative_sample_root(parent, second)
	if first_root != second_root:
		parent[second_root] = first_root


static func _count_negative_samples(field: PackedFloat32Array) -> int:
	var count := 0
	for value in field:
		if value < 0.0:
			count += 1
	return count

static func _field_index(x: int, y: int, z: int, nx: int, ny: int) -> int:
	return (z * ny + y) * nx + x


static func _wood_distance(point: Vector3, segments: Array[Dictionary]) -> float:
	var distance := 1.0e6
	for segment in segments:
		var start: Vector3 = segment["start"]
		var finish: Vector3 = segment["finish"]
		var axis := finish - start
		var length_squared := axis.length_squared()
		var t := clampf((point - start).dot(axis) / length_squared, 0.0, 1.0)
		var radius := lerpf(
			float(segment["start_radius"]),
			float(segment["end_radius"]),
			t
		)
		var capsule_distance := point.distance_to(start + axis * t) - radius
		distance = _smooth_min(distance, capsule_distance, WOOD_BLEND_RADIUS_M)
	return distance


static func _smooth_min(a: float, b: float, blend: float) -> float:
	var h := maxf(blend - absf(a - b), 0.0) / blend
	return minf(a, b) - h * h * blend * 0.25


static func _polygonize_tetra(
	vertices: PackedVector3Array,
	indices: PackedInt32Array,
	vertex_lookup: Dictionary,
	intersection_cache: Dictionary,
	counters: Dictionary,
	positions: Array[Vector3],
	values: PackedFloat32Array,
	lattice_indices: PackedInt32Array,
	tetra: Array
) -> void:
	var inside: Array[int] = []
	var outside: Array[int] = []
	for local_index in range(4):
		var corner_index := int(tetra[local_index])
		if values[corner_index] < 0.0:
			inside.append(corner_index)
		else:
			outside.append(corner_index)

	if inside.is_empty() or outside.is_empty():
		return

	var inside_center := Vector3.ZERO
	var outside_center := Vector3.ZERO
	for corner_index in inside:
		inside_center += positions[corner_index]
	inside_center /= float(inside.size())
	for corner_index in outside:
		outside_center += positions[corner_index]
	outside_center /= float(outside.size())
	var outward_direction := outside_center - inside_center

	if inside.size() == 1:
		var a := inside[0]
		_emit_triangle(
			vertices, indices, vertex_lookup,
			_cached_intersection(positions, values, lattice_indices, a, outside[0], intersection_cache, counters),
			_cached_intersection(positions, values, lattice_indices, a, outside[1], intersection_cache, counters),
			_cached_intersection(positions, values, lattice_indices, a, outside[2], intersection_cache, counters),
			outward_direction,
			counters
		)
	elif inside.size() == 3:
		var a := outside[0]
		_emit_triangle(
			vertices, indices, vertex_lookup,
			_cached_intersection(positions, values, lattice_indices, a, inside[0], intersection_cache, counters),
			_cached_intersection(positions, values, lattice_indices, a, inside[1], intersection_cache, counters),
			_cached_intersection(positions, values, lattice_indices, a, inside[2], intersection_cache, counters),
			outward_direction,
			counters
		)
	else:
		var a := inside[0]
		var b := inside[1]
		var c := outside[0]
		var d := outside[1]
		var ac := _cached_intersection(positions, values, lattice_indices, a, c, intersection_cache, counters)
		var ad := _cached_intersection(positions, values, lattice_indices, a, d, intersection_cache, counters)
		var bc := _cached_intersection(positions, values, lattice_indices, b, c, intersection_cache, counters)
		var bd := _cached_intersection(positions, values, lattice_indices, b, d, intersection_cache, counters)
		_emit_triangle(vertices, indices, vertex_lookup, ac, ad, bd, outward_direction, counters)
		_emit_triangle(vertices, indices, vertex_lookup, ac, bd, bc, outward_direction, counters)


static func _indexed_vertex(
	vertices: PackedVector3Array,
	vertex_lookup: Dictionary,
	point: Vector3
) -> int:
	var key := point.snapped(Vector3.ONE * 0.00001)
	if vertex_lookup.has(key):
		return int(vertex_lookup[key])
	var index := vertices.size()
	vertices.append(key)
	vertex_lookup[key] = index
	return index


static func _emit_triangle(
	vertices: PackedVector3Array,
	indices: PackedInt32Array,
	vertex_lookup: Dictionary,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	outward_direction: Vector3,
	counters: Dictionary
) -> void:
	counters["candidate_triangles"] = int(counters["candidate_triangles"]) + 1
	var face_normal := (b - a).cross(c - a)
	if face_normal.length_squared() <= 0.000000000000000000000001:
		counters["degenerate_area_rejections"] = int(counters["degenerate_area_rejections"]) + 1
		return
	if face_normal.dot(outward_direction) < 0.0:
		var swap := b
		b = c
		c = swap
	var index_a := _indexed_vertex(vertices, vertex_lookup, a)
	var index_b := _indexed_vertex(vertices, vertex_lookup, b)
	var index_c := _indexed_vertex(vertices, vertex_lookup, c)
	if index_a == index_b or index_b == index_c or index_c == index_a:
		counters["duplicate_index_rejections"] = int(counters["duplicate_index_rejections"]) + 1
		return
	indices.append(index_a)
	indices.append(index_b)
	indices.append(index_c)
	counters["emitted_triangles"] = int(counters["emitted_triangles"]) + 1


static func _cached_intersection(
	positions: Array[Vector3],
	values: PackedFloat32Array,
	lattice_indices: PackedInt32Array,
	corner_a: int,
	corner_b: int,
	cache: Dictionary,
	counters: Dictionary
) -> Vector3:
	var lattice_a := int(lattice_indices[corner_a])
	var lattice_b := int(lattice_indices[corner_b])
	var low := mini(lattice_a, lattice_b)
	var high := maxi(lattice_a, lattice_b)
	var key := "%d:%d" % [low, high]
	if cache.has(key):
		counters["intersection_cache_hits"] = int(counters["intersection_cache_hits"]) + 1
		return cache[key]
	counters["intersection_cache_misses"] = int(counters["intersection_cache_misses"]) + 1
	if absf(values[corner_a] - values[corner_b]) <= 0.000001:
		counters["near_equal_interpolation_edges"] = int(counters["near_equal_interpolation_edges"]) + 1
	var point: Vector3
	if lattice_a <= lattice_b:
		point = _intersection(
			positions[corner_a], positions[corner_b],
			values[corner_a], values[corner_b]
		)
	else:
		point = _intersection(
			positions[corner_b], positions[corner_a],
			values[corner_b], values[corner_a]
		)
	cache[key] = point
	return point


static func _intersection(a: Vector3, b: Vector3, value_a: float, value_b: float) -> Vector3:
	var denominator := value_a - value_b
	var t := 0.5
	if denominator != 0.0:
		t = clampf(value_a / denominator, 0.0, 1.0)
	return a.lerp(b, t).snapped(Vector3.ONE * 0.00001)

