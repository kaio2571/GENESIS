extends SceneTree

const Terrain = preload("res://scripts/geography/genesis_terrain.gd")
const Spatial = preload("res://scripts/core/genesis_spatial.gd")

var passed := 0
var failed := 0


func _initialize() -> void:
    call_deferred("_run_tests")


func _check(condition: bool, description: String) -> void:
    if condition:
        passed += 1
    else:
        failed += 1
        printerr("FAIL: " + description)


func _plane(
    width: int,
    height: int,
    spacing_x: float,
    spacing_z: float,
    gradient_x: float,
    gradient_z: float,
    offset: float = 10.0
) -> PackedFloat32Array:
    var values := PackedFloat32Array()
    values.resize(width * height)

    for z in range(height):
        for x in range(width):
            values[z * width + x] = (
                offset
                + gradient_x * float(x) * spacing_x
                + gradient_z * float(z) * spacing_z
            )

    return values


func _spatial(nx: int = 8, nz: int = 8, sx: float = 1.0, sz: float = 1.0):
    return Spatial.new(
        Vector2.ZERO,
        Vector2(float(nx) * sx, float(nz) * sz),
        Vector2i(nx, nz)
    )


func _near(a: float, b: float, tolerance: float = 0.0001) -> bool:
    return absf(a - b) <= tolerance


func _run_tests() -> void:
    _test_flat_plane()
    _test_x_plane()
    _test_z_plane()
    _test_combined_plane()
    _test_anisotropic_grid()
    _test_normals()
    _test_orientation()
    _test_determinism()
    _test_input_validation()
    _test_array_contract()
    _test_boundary_derivatives()

    print("GENESIS TERRAIN TESTS")
    print("Passed: %d | Failed: %d" % [passed, failed])
    quit(1 if failed > 0 else 0)


func _test_flat_plane() -> void:
    var spatial = _spatial()
    var values = _plane(9, 9, 1.0, 1.0, 0.0, 0.0)
    var result = Terrain.analyze(spatial, values)

    _check(result.get("ok", false), "flat plane accepted")
    if not result.get("ok", false):
        return

    var center := 4 * 9 + 4
    _check(_near(result["slope_rad"][center], 0.0), "flat slope is zero")
    _check(
        result["aspect_valid_mask"][center] == 0,
        "flat aspect is undefined"
    )
    _check(
        result["surface_normals"][center].is_equal_approx(Vector3.UP),
        "flat normal points upward"
    )


func _test_x_plane() -> void:
    var spatial = _spatial()
    var values = _plane(9, 9, 1.0, 1.0, 0.1, 0.0)
    var result = Terrain.analyze(spatial, values)

    _check(result.get("ok", false), "X plane accepted")
    if not result.get("ok", false):
        return

    var center := 4 * 9 + 4
    _check(_near(result["gradient_x"][center], 0.1), "X gradient is correct")
    _check(_near(result["gradient_z"][center], 0.0), "Z gradient is zero")
    _check(
        _near(result["slope_percent"][center], 10.0),
        "X slope percentage is correct"
    )
    _check(
        _near(rad_to_deg(result["slope_rad"][center]), rad_to_deg(atan(0.1))),
        "X slope angle is correct"
    )


func _test_z_plane() -> void:
    var spatial = _spatial()
    var values = _plane(9, 9, 1.0, 1.0, 0.0, 0.2)
    var result = Terrain.analyze(spatial, values)

    _check(result.get("ok", false), "Z plane accepted")
    if not result.get("ok", false):
        return

    var center := 4 * 9 + 4
    _check(_near(result["gradient_x"][center], 0.0), "X gradient is zero")
    _check(_near(result["gradient_z"][center], 0.2), "Z gradient is correct")
    _check(
        _near(result["slope_percent"][center], 20.0),
        "Z slope percentage is correct"
    )


func _test_combined_plane() -> void:
    var spatial = _spatial()
    var values = _plane(9, 9, 1.0, 1.0, 0.3, 0.4)
    var result = Terrain.analyze(spatial, values)

    _check(result.get("ok", false), "combined plane accepted")
    if not result.get("ok", false):
        return

    var center := 4 * 9 + 4
    _check(_near(result["gradient_x"][center], 0.3), "combined X derivative")
    _check(_near(result["gradient_z"][center], 0.4), "combined Z derivative")
    _check(
        _near(result["slope_percent"][center], 50.0),
        "combined gradient magnitude is 50 percent"
    )
    _check(
        _near(rad_to_deg(result["slope_rad"][center]), rad_to_deg(atan(0.5))),
        "combined slope angle is correct"
    )


func _test_anisotropic_grid() -> void:
    var spatial = _spatial(8, 6, 2.0, 4.0)
    var values = _plane(9, 7, 2.0, 4.0, 0.3, 0.4)
    var result = Terrain.analyze(spatial, values)

    _check(result.get("ok", false), "anisotropic grid accepted")
    if not result.get("ok", false):
        return

    var center := 3 * 9 + 4
    _check(_near(result["gradient_x"][center], 0.3), "anisotropic X derivative")
    _check(_near(result["gradient_z"][center], 0.4), "anisotropic Z derivative")


func _test_normals() -> void:
    var spatial = _spatial()
    var values = _plane(9, 9, 1.0, 1.0, 0.3, 0.4)
    var result = Terrain.analyze(spatial, values)

    if not result.get("ok", false):
        _check(false, "normal test input accepted")
        return

    var normal: Vector3 = result["surface_normals"][40]
    var expected := Vector3(-0.3, 1.0, -0.4).normalized()

    _check(_near(normal.length(), 1.0), "normal has unit length")
    _check(normal.is_equal_approx(expected), "normal matches analytical plane")


func _test_orientation() -> void:
    var cases := [
        {"gx": 0.0, "gz": 0.2, "angle": 180.0, "label": "downhill -Z"},
        {"gx": 0.0, "gz": -0.2, "angle": 0.0, "label": "downhill +Z"},
        {"gx": 0.2, "gz": 0.0, "angle": 270.0, "label": "downhill -X"},
        {"gx": -0.2, "gz": 0.0, "angle": 90.0, "label": "downhill +X"}
    ]

    for item in cases:
        var values = _plane(
            9, 9, 1.0, 1.0, item["gx"], item["gz"]
        )
        var result = Terrain.analyze(_spatial(), values)
        if not result.get("ok", false):
            _check(false, "orientation input: " + item["label"])
            continue

        var actual := rad_to_deg(result["aspect_rad"][40])
        _check(
            _near(actual, item["angle"], 0.01),
            "orientation " + item["label"]
        )


func _test_determinism() -> void:
    var spatial = _spatial()
    var values = _plane(9, 9, 1.0, 1.0, 0.3, -0.2)
    var first = Terrain.analyze(spatial, values)
    var second = Terrain.analyze(spatial, values)

    _check(first.get("ok", false) and second.get("ok", false), "deterministic inputs accepted")
    if not first.get("ok", false) or not second.get("ok", false):
        return

    _check(first["gradient_x"] == second["gradient_x"], "X derivative deterministic")
    _check(first["gradient_z"] == second["gradient_z"], "Z derivative deterministic")
    _check(first["surface_normals"] == second["surface_normals"], "normals deterministic")


func _test_input_validation() -> void:
    var spatial = _spatial()
    var valid = _plane(9, 9, 1.0, 1.0, 0.0, 0.0)

    _check(
        Terrain.analyze(null, valid)["error"] == "INVALID_SPATIAL",
        "null spatial rejected"
    )

    var short_values := PackedFloat32Array([1.0, 2.0])
    _check(
        Terrain.analyze(spatial, short_values)["error"] == "ELEVATION_SIZE_MISMATCH",
        "incorrect elevation count rejected"
    )

    var invalid_values: PackedFloat32Array = valid.duplicate()
    invalid_values[10] = NAN
    _check(
        Terrain.analyze(spatial, invalid_values)["error"] == "NON_FINITE_ELEVATION",
        "NaN elevation rejected"
    )

    var small = _spatial(1, 8)
    _check(
        Terrain.analyze(small, PackedFloat32Array())["error"] == "GRID_TOO_SMALL",
        "grid with fewer than three vertices on X rejected"
    )


func _test_array_contract() -> void:
    var result = Terrain.analyze(
        _spatial(),
        _plane(9, 9, 1.0, 1.0, 0.1, 0.2)
    )

    _check(result.get("ok", false), "array contract input accepted")
    if not result.get("ok", false):
        return

    var expected := 81
    for key in [
        "elevation_m",
        "gradient_x",
        "gradient_z",
        "slope_rad",
        "slope_percent",
        "aspect_rad",
        "surface_normals",
        "valid_mask",
        "aspect_valid_mask"
    ]:
        _check(result[key].size() == expected, key + " has expected size")

    _check(
        result["valid_mask"].count(1) == expected,
        "all finite samples marked valid"
    )


func _test_boundary_derivatives() -> void:
    var spatial = _spatial(8, 6, 2.0, 4.0)
    var values = _plane(9, 7, 2.0, 4.0, 0.3, 0.4)
    var result = Terrain.analyze(spatial, values)

    if not result.get("ok", false):
        _check(false, "boundary input accepted")
        return

    var indices := [0, 8, 54, 62, 4, 58, 27, 35]
    var all_correct := true

    for index in indices:
        if not _near(result["gradient_x"][index], 0.3):
            all_correct = false
        if not _near(result["gradient_z"][index], 0.4):
            all_correct = false

    _check(all_correct, "second-order boundary derivatives match plane")
