extends SceneTree

const Units = preload("res://scripts/core/genesis_units.gd")

var passed: int = 0
var failures: int = 0

func _initialize() -> void:
    print("========== GENESIS PHYSICS TESTS ==========")

    var ticks: int = int(
        ProjectSettings.get_setting(
            "physics/common/physics_ticks_per_second", -1
        )
    )

    var gravity: float = float(
        ProjectSettings.get_setting(
            "physics/3d/default_gravity", -1.0
        )
    )

    var gravity_vector: Vector3 = ProjectSettings.get_setting(
        "physics/3d/default_gravity_vector", Vector3.ZERO
    )

    _check(
        "Engine physics frequency",
        Engine.physics_ticks_per_second == Units.PHYSICS_TICK_HZ
    )

    _check(
        "Configured physics frequency",
        ticks == Units.PHYSICS_TICK_HZ
    )

    _check(
        "Configured gravity",
        absf(gravity - Units.GRAVITY_M_S2) <= 0.000001
    )

    _check(
        "Gravity direction",
        gravity_vector.distance_to(Vector3.DOWN) <= 0.000001
    )

    _check(
        "Genesis gravity contract",
        absf(Units.GRAVITY_M_S2 - 9.80665) <= 0.000001
    )

    print("-------------------------------------------")
    print("PASSED: ", passed)
    print("FAILED: ", failures)
    print("===========================================")

    quit(1 if failures > 0 else 0)


func _check(label: String, condition: bool) -> void:
    if condition:
        passed += 1
        print("[PASS] ", label)
    else:
        failures += 1
        print("[FAIL] ", label)
