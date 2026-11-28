extends SceneTree

const Spatial = preload("res://scripts/core/genesis_spatial.gd")
const GenesisEnvironmentModule = preload("res://scripts/environment/genesis_environment.gd")

var passed := 0
var failed := 0


func _initialize() -> void:
    call_deferred("_run")


func _run() -> void:
    _test_default_reference_temperature()
    _test_temperature_lapse_rate()
    _test_temperature_below_reference_elevation()
    _test_uniform_precipitation_conversion()
    _test_zero_precipitation()
    _test_invalid_spatial()
    _test_elevation_size_mismatch()
    _test_non_finite_elevation()
    _test_invalid_reference_temperature()
    _test_invalid_reference_elevation()
    _test_invalid_lapse_rate()
    _test_invalid_precipitation()
    _test_non_physical_temperature()
    _test_rectangular_grid()
    _test_deterministic_output()
    _test_input_is_not_modified()
    _test_output_metadata()

    print("\nGENESIS ENVIRONMENT TESTS")
    print("Passed: %d | Failed: %d" % [passed, failed])
    quit(0 if failed == 0 else 1)


func _assert(condition: bool, label: String) -> void:
    if condition:
        passed += 1
        print("PASS: " + label)
    else:
        failed += 1
        push_error("FAIL: " + label)


func _make_spatial(
    cells: Vector2i = Vector2i(2, 2)
) -> GenesisSpatial:
    return Spatial.new(
        Vector2(-2.0, -2.0),
        Vector2(4.0, 4.0),
        cells
    )


func _flat_elevation(
    spatial: GenesisSpatial,
    value: float
) -> PackedFloat32Array:
    var count := (spatial.cells_xz.x + 1) * (spatial.cells_xz.y + 1)
    var result := PackedFloat32Array()
    result.resize(count)
    result.fill(value)
    return result


func _test_default_reference_temperature() -> void:
    var spatial := _make_spatial()
    var result := GenesisEnvironmentModule.initialize(
        spatial,
        _flat_elevation(spatial, 0.0)
    )
    _assert(result.ok, "default configuration is accepted")
    if result.ok:
        var values: PackedFloat32Array = result.temperature_k
        _assert(
            is_equal_approx(values[0], 288.15),
            "sea-level temperature uses default reference"
        )


func _test_temperature_lapse_rate() -> void:
    var spatial := _make_spatial()
    var elevations := _flat_elevation(spatial, 0.0)
    elevations[4] = 1000.0
    var result := GenesisEnvironmentModule.initialize(spatial, elevations)
    _assert(result.ok, "altitude temperature field is generated")
    if result.ok:
        var values: PackedFloat32Array = result.temperature_k
        _assert(
            is_equal_approx(values[4], 281.65),
            "temperature decreases by 6.5 K per 1000 m"
        )


func _test_temperature_below_reference_elevation() -> void:
    var spatial := _make_spatial()
    var elevations := _flat_elevation(spatial, -100.0)
    var result := GenesisEnvironmentModule.initialize(spatial, elevations)
    _assert(result.ok, "negative elevation is accepted")
    if result.ok:
        var values: PackedFloat32Array = result.temperature_k
        _assert(
            is_equal_approx(values[0], 288.8),
            "temperature increases below reference elevation"
        )


func _test_uniform_precipitation_conversion() -> void:
    var spatial := _make_spatial()
    var result := GenesisEnvironmentModule.initialize(
        spatial,
        _flat_elevation(spatial, 0.0),
        {"precipitation_mm_per_hour": 1.0}
    )
    _assert(result.ok, "precipitation forcing is accepted")
    if result.ok:
        _assert(
            is_equal_approx(
                result.precipitation_rate_m_s,
                1.0 / 3600000.0
            ),
            "1 mm/h converts to metres per second"
        )


func _test_zero_precipitation() -> void:
    var spatial := _make_spatial()
    var result := GenesisEnvironmentModule.initialize(
        spatial,
        _flat_elevation(spatial, 0.0)
    )
    _assert(
        result.ok and is_zero_approx(result.precipitation_rate_m_s),
        "default precipitation forcing is zero"
    )


func _test_invalid_spatial() -> void:
    var result := GenesisEnvironmentModule.initialize(
        null,
        PackedFloat32Array()
    )
    _assert(
        not result.ok and result.error == "INVALID_SPATIAL",
        "null spatial contract is rejected"
    )


func _test_elevation_size_mismatch() -> void:
    var spatial := _make_spatial()
    var result := GenesisEnvironmentModule.initialize(
        spatial,
        PackedFloat32Array([1.0, 2.0])
    )
    _assert(
        not result.ok and result.error == "ELEVATION_SIZE_MISMATCH",
        "incorrect elevation array size is rejected"
    )


func _test_non_finite_elevation() -> void:
    var spatial := _make_spatial()
    var elevations := _flat_elevation(spatial, 0.0)
    elevations[2] = NAN
    var result := GenesisEnvironmentModule.initialize(spatial, elevations)
    _assert(
        not result.ok and result.error == "NON_FINITE_ELEVATION",
        "non-finite elevation is rejected"
    )


func _test_invalid_reference_temperature() -> void:
    var spatial := _make_spatial()
    var result := GenesisEnvironmentModule.initialize(
        spatial,
        _flat_elevation(spatial, 0.0),
        {"reference_temperature_k": 0.0}
    )
    _assert(
        not result.ok and result.error == "INVALID_REFERENCE_TEMPERATURE",
        "non-positive reference temperature is rejected"
    )


func _test_invalid_reference_elevation() -> void:
    var spatial := _make_spatial()
    var result := GenesisEnvironmentModule.initialize(
        spatial,
        _flat_elevation(spatial, 0.0),
        {"reference_elevation_m": INF}
    )
    _assert(
        not result.ok and result.error == "INVALID_REFERENCE_ELEVATION",
        "non-finite reference elevation is rejected"
    )


func _test_invalid_lapse_rate() -> void:
    var spatial := _make_spatial()
    var result := GenesisEnvironmentModule.initialize(
        spatial,
        _flat_elevation(spatial, 0.0),
        {"lapse_rate_k_per_m": NAN}
    )
    _assert(
        not result.ok and result.error == "INVALID_LAPSE_RATE",
        "non-finite lapse rate is rejected"
    )


func _test_invalid_precipitation() -> void:
    var spatial := _make_spatial()
    var result := GenesisEnvironmentModule.initialize(
        spatial,
        _flat_elevation(spatial, 0.0),
        {"precipitation_mm_per_hour": -1.0}
    )
    _assert(
        not result.ok and result.error == "INVALID_PRECIPITATION",
        "negative precipitation forcing is rejected"
    )


func _test_non_physical_temperature() -> void:
    var spatial := _make_spatial()
    var elevations := _flat_elevation(spatial, 50000.0)
    var result := GenesisEnvironmentModule.initialize(spatial, elevations)
    _assert(
        not result.ok and result.error == "NON_PHYSICAL_TEMPERATURE",
        "non-positive resulting temperature is rejected"
    )


func _test_rectangular_grid() -> void:
    var spatial := Spatial.new(
        Vector2(-4.0, -2.0),
        Vector2(8.0, 4.0),
        Vector2i(4, 2)
    )
    var result := GenesisEnvironmentModule.initialize(
        spatial,
        _flat_elevation(spatial, 50.0)
    )
    _assert(result.ok, "rectangular spatial grid is supported")
    if result.ok:
        _assert(
            result.grid_size == Vector2i(5, 3),
            "rectangular grid vertex dimensions are preserved"
        )
        _assert(
            result.temperature_k.size() == 15,
            "rectangular field contains all grid vertices"
        )


func _test_deterministic_output() -> void:
    var spatial := _make_spatial()
    var elevations := _flat_elevation(spatial, 125.0)
    var config := {"precipitation_mm_per_hour": 2.5}
    var first := GenesisEnvironmentModule.initialize(spatial, elevations, config)
    var second := GenesisEnvironmentModule.initialize(spatial, elevations, config)
    _assert(
        first.ok and second.ok
        and first.temperature_k == second.temperature_k
        and is_equal_approx(
            first.precipitation_rate_m_s,
            second.precipitation_rate_m_s
        ),
        "identical inputs produce identical environmental state"
    )


func _test_input_is_not_modified() -> void:
    var spatial := _make_spatial()
    var elevations := _flat_elevation(spatial, 250.0)
    var original := elevations.duplicate()
    GenesisEnvironmentModule.initialize(spatial, elevations)
    _assert(
        elevations == original,
        "initialization does not mutate source elevation"
    )


func _test_output_metadata() -> void:
    var spatial := _make_spatial()
    var result := GenesisEnvironmentModule.initialize(
        spatial,
        _flat_elevation(spatial, 0.0)
    )
    _assert(
        result.ok
        and result.schema == "GENESIS_ENVIRONMENT_V0_1"
        and result.provenance.weather_simulation == false
        and result.provenance.soil_moisture_simulation == false,
        "schema and model provenance are explicit"
    )
