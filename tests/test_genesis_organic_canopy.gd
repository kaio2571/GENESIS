extends SceneTree

const GenesisTreeGenerator = preload("res://scripts/vegetation/genesis_tree_generator.gd")
const GenesisOrganicCanopy = preload("res://scripts/vegetation/genesis_organic_canopy.gd")

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if not condition:
		push_error("FAIL: " + message)
		quit(1)
		return
	print("PASS: " + message)

func _run() -> void:
	var skeleton := GenesisTreeGenerator._build_skeleton(_seeded_rng(20261128))
	var first := GenesisOrganicCanopy.build_mesh(20261128, skeleton)
	if first == null or first.get_surface_count() != 1:
		_check(false, "organic canopy is one render surface")
		quit(1)
		return
	var repeated := GenesisOrganicCanopy.build_mesh(20261128, skeleton)
	var alternate := GenesisOrganicCanopy.build_mesh(20261129, skeleton)
	if repeated == null or alternate == null:
		_check(false, "canopy generation returns meshes for repeated and alternate seeds")
		quit(1)
		return
	_check(first != null and first.get_surface_count() == 1, "organic canopy is one render surface")
	_check(first.surface_get_array_len(0) > 1000, "canopy contains volumetric surface geometry")
	_check(first.surface_get_arrays(0) == repeated.surface_get_arrays(0), "same seed reproduces canopy geometry")
	_check(first.surface_get_arrays(0) != alternate.surface_get_arrays(0), "alternate seed changes canopy geometry")
	_check(GenesisOrganicCanopy.CANOPY_VOLUME_COUNT == 9, "canopy uses the declared overlapping volume count")
	print("GENESIS ORGANIC CANOPY TESTS: PASS")
	quit(0)

func _seeded_rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng
