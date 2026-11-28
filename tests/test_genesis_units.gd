extends SceneTree

const Units = preload("res://scripts/core/genesis_units.gd")

var failures: int = 0
var passed: int = 0


func _initialize() -> void:
    _check_equal(Units.METERS_PER_GU, 1.0, "1 GU = 1 m")
    _check_equal(Units.gu_to_meters(12.5), 12.5, "GU to metres")
    _check_equal(Units.meters_to_gu(12.5), 12.5, "metres to GU")
    _check_equal(Units.km_to_meters(1.0), 1000.0, "km to m")
    _check_equal(Units.km2_to_m2(1.0), 1000000.0, "km2 to m2")
    _check_equal(
        Units.mm_per_hour_to_m_per_second(1.0),
        1.0 / 3600000.0,
        "mm/h to m/s"
    )
    _check_equal(Units.celsius_to_kelvin(0.0), 273.15, "Celsius to Kelvin")
    _check_equal(Units.kelvin_to_celsius(273.15), 0.0, "Kelvin to Celsius")
    _check_equal(
        Units.STANDARD_TERRAIN_SIZE_M / float(Units.STANDARD_TERRAIN_CELLS),
        Units.STANDARD_TERRAIN_CELL_SIZE_M,
        "terrain cell spacing"
    )

    print("")
    print("GENESIS unit tests: %d passed, %d failed." % [passed, failures])

    if failures > 0:
        push_error("GENESIS unit tests failed.")
        quit(1)
    else:
        print("GENESIS unit tests completed successfully.")
        quit(0)


func _check_equal(actual: float, expected: float, label: String) -> void:
    if not is_equal_approx(actual, expected):
        failures += 1
        push_error("%s failed: got %f expected %f" % [label, actual, expected])
    else:
        passed += 1
        print("PASS: %s" % label)
