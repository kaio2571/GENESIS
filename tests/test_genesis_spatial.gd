extends SceneTree

const Spatial = preload("res://scripts/core/genesis_spatial.gd")

var passed := 0
var failed := 0


func _initialize() -> void:
    call_deferred("_run_tests")


func _run_tests() -> void:
    _test_world_bounds()
    _test_world_to_cell()
    _test_vertex_and_inverse_conversions()
    _test_rectangular_world()
    _test_anisotropic_grid()
    _test_invalid_inputs()

    print("")
    print("GENESIS SPATIAL TESTS")
    print("Passed: %d | Failed: %d" % [passed, failed])

    if failed > 0:
        quit(1)
    else:
        quit(0)


func _check(condition: bool, description: String) -> void:
    if condition:
        passed += 1
        print("PASS: " + description)
    else:
        failed += 1
        printerr("FAIL: " + description)


func _test_world_bounds() -> void:
    var spatial = Spatial.new()

    _check(spatial.is_valid(), "default spatial configuration is valid")
    _check(
        spatial.contains_world_position(Vector2(-128.0, -128.0)),
        "minimum world corner is inside"
    )
    _check(
        spatial.contains_world_position(Vector2(128.0, 128.0)),
        "maximum world corner is inside"
    )
    _check(
        not spatial.contains_world_position(Vector2(128.001, 0.0)),
        "position outside world is rejected"
    )


func _test_world_to_cell() -> void:
    var spatial = Spatial.new()

    _check(
        spatial.world_to_cell(Vector2(-128.0, -128.0)) == Vector2i(0, 0),
        "minimum corner maps to first cell"
    )
    _check(
        spatial.world_to_cell(Vector2(0.0, 0.0)) == Vector2i(64, 64),
        "world center maps to cell 64,64"
    )
    _check(
        spatial.world_to_cell(Vector2(128.0, 128.0)) == Vector2i(127, 127),
        "maximum corner maps to final cell"
    )
    _check(
        spatial.world_to_cell(Vector2(-0.0001, 0.0)) == Vector2i(63, 64),
        "position before internal boundary maps to previous cell"
    )
    _check(
        spatial.world_to_cell(Vector2(0.0, 0.0)) == Vector2i(64, 64),
        "position on internal boundary maps to next cell"
    )


func _test_vertex_and_inverse_conversions() -> void:
    var spatial = Spatial.new()

    _check(
        spatial.world_to_vertex(Vector2(128.0, 128.0)) == Vector2i(128, 128),
        "maximum world corner maps to final vertex"
    )

    var vertex_position: Variant = spatial.vertex_to_world(Vector2i(64, 64))
    _check(
        vertex_position is Vector2
        and vertex_position.is_equal_approx(Vector2(0.0, 0.0)),
        "vertex converts back to world position"
    )

    var cell_center: Variant = spatial.cell_to_world_center(Vector2i(64, 64))
    _check(
        cell_center is Vector2
        and cell_center.is_equal_approx(Vector2(1.0, 1.0)),
        "cell converts to its physical center"
    )

    _check(
        spatial.world_to_cell(cell_center) == Vector2i(64, 64),
        "cell center converts back to its original cell"
    )


func _test_rectangular_world() -> void:
    var spatial = Spatial.new(
        Vector2(-10.0, 20.0),
        Vector2(40.0, 20.0),
        Vector2i(20, 10)
    )

    _check(spatial.is_valid(), "rectangular world configuration is valid")
    _check(
        spatial.get_cell_size_xz_m().is_equal_approx(Vector2(2.0, 2.0)),
        "rectangular world supports declared X/Z spacing"
    )
    _check(
        spatial.world_to_cell(Vector2(-5.0, 25.0)) == Vector2i(2, 2),
        "rectangular world uses configured origin"
    )
    _check(
        spatial.world_to_vertex(Vector2(30.0, 40.0)) == Vector2i(20, 10),
        "rectangular maximum maps to final vertex"
    )


func _test_anisotropic_grid() -> void:
    var spatial = Spatial.new(
        Vector2(-10.0, 20.0),
        Vector2(40.0, 40.0),
        Vector2i(20, 10)
    )
    var position := Vector2(-6.8, 26.4)

    _check(
        spatial.get_cell_size_xz_m().is_equal_approx(Vector2(2.0, 4.0)),
        "anisotropic grid preserves independent X/Z spacing"
    )
    _check(
        spatial.world_to_vertex_floor(position) == Vector2i(1, 1),
        "floor conversion selects lower grid vertex"
    )
    _check(
        spatial.world_to_vertex(position) == Vector2i(2, 2),
        "nearest conversion remains distinct from floor conversion"
    )


func _test_invalid_inputs() -> void:
    var invalid_size = Spatial.new(
        Vector2.ZERO,
        Vector2(0.0, 20.0),
        Vector2i(10, 10)
    )
    var invalid_resolution = Spatial.new(
        Vector2.ZERO,
        Vector2(20.0, 20.0),
        Vector2i(10, 0)
    )
    var spatial = Spatial.new()

    _check(not invalid_size.is_valid(), "zero world dimension is invalid")
    _check(not invalid_resolution.is_valid(), "zero cell count is invalid")
    _check(
        spatial.world_to_cell(Vector2(129.0, 0.0)) == Spatial.INVALID_INDEX,
        "outside cell conversion returns invalid index"
    )
    _check(
        spatial.cell_to_world_center(Vector2i(128, 0)) == null,
        "invalid cell index returns null"
    )
    _check(
        spatial.vertex_to_world(Vector2i(129, 0)) == null,
        "invalid vertex index returns null"
    )
