extends SceneTree

const Seed = preload("res://scripts/core/genesis_seed.gd")

var passed: int = 0
var failed: int = 0


func _initialize() -> void:
    call_deferred("_run_tests")


func _run_tests() -> void:
    _test_determinism()
    _test_domain_separation()
    _test_master_seed_sensitivity()
    _test_seed_ranges()
    _test_noise_seed_ranges()
    _test_rng_compatibility()
    _test_noise_compatibility()
    _test_domain_validation()
    _test_valid_domain_grammar()
    _test_domain_sample_collisions()
    _test_int64_boundaries()
    _test_noise_signed_distribution()
    _test_negative_master_seed()

    print("")
    print("GENESIS SEED TESTS")
    print("Passed: %d | Failed: %d" % [passed, failed])

    quit(1 if failed > 0 else 0)


func _check(condition: bool, description: String) -> void:
    if condition:
        passed += 1
        print("PASS: " + description)
    else:
        failed += 1
        printerr("FAIL: " + description)


func _test_determinism() -> void:
    var first := Seed.derive_seed(20261128, "terrain")
    var second := Seed.derive_seed(20261128, "terrain")

    _check(first == second, "same input produces identical seed")

    _check(
        first == 954526946806169298,
        "SEED_V1 terrain reference vector remains stable"
    )


func _test_domain_separation() -> void:
    var terrain := Seed.derive_seed(20261128, "terrain")
    var vegetation := Seed.derive_seed(20261128, "vegetation")
    var detail := Seed.derive_seed(20261128, "detail")

    _check(terrain != vegetation, "terrain and vegetation domains differ")
    _check(terrain != detail, "terrain and detail domains differ")
    _check(vegetation != detail, "vegetation and detail domains differ")


func _test_master_seed_sensitivity() -> void:
    var first := Seed.derive_seed(20261128, "terrain")
    var second := Seed.derive_seed(20261129, "terrain")

    _check(first != second, "master seed changes derived identity")


func _test_seed_ranges() -> void:
    var value := Seed.derive_seed(20261128, "terrain")

    _check(
        value >= 0 and value < (1 << Seed.SEED_BITS),
        "derived identity remains inside unsigned 60-bit range"
    )


func _test_noise_seed_ranges() -> void:
    var value: Variant = Seed.derive_noise_seed(20261128, "terrain")

    _check(
        value != null and int(value) >= -2147483648 and int(value) <= 2147483647,
        "FastNoiseLite seed fits signed 32-bit range"
    )

    _check(
        value == Seed.derive_noise_seed(20261128, "terrain"),
        "noise seed derivation is deterministic"
    )


func _test_rng_compatibility() -> void:
    var rng := RandomNumberGenerator.new()
    var seed_value := Seed.derive_seed(20261128, "vegetation")

    rng.seed = seed_value
    var first := rng.randf()

    rng.seed = seed_value
    var second := rng.randf()

    _check(first == second, "RNG reproduces its sequence from derived seed")


func _test_noise_compatibility() -> void:
    var noise := FastNoiseLite.new()
    var seed_value: Variant = Seed.derive_noise_seed(20261128, "terrain")

    noise.seed = int(seed_value)
    var first := noise.get_noise_2d(12.5, 42.5)

    noise.seed = int(seed_value)
    var second := noise.get_noise_2d(12.5, 42.5)

    _check(first == second, "FastNoiseLite reproduces its noise sample")


func _test_domain_validation() -> void:
    _check(
        Seed.derive_seed(20261128, "") == Seed.INVALID_SEED,
        "empty domain is rejected"
    )

    _check(
        Seed.derive_seed(20261128, " Terrain") == Seed.INVALID_SEED,
        "leading whitespace is rejected"
    )

    _check(
        Seed.derive_seed(20261128, "Terrain") == Seed.INVALID_SEED,
        "uppercase domain is rejected"
    )

    _check(
        Seed.derive_seed(20261128, "terrain/ecology") == Seed.INVALID_SEED,
        "unsupported domain characters are rejected"
    )

    _check(
        Seed.derive_noise_seed(20261128, "") == null,
        "invalid noise domain returns null instead of a valid seed"
    )


func _test_valid_domain_grammar() -> void:
    var valid_domains: Array[String] = [
        "terrain",
        "vegetation",
        "detail",
        "climate-v2",
        "flora_01",
        "ecology.region"
    ]

    var all_valid := true

    for domain in valid_domains:
        if Seed.derive_seed(20261128, domain) == Seed.INVALID_SEED:
            all_valid = false

    _check(all_valid, "valid domain identifiers are accepted")


func _test_domain_sample_collisions() -> void:
    var seen: Dictionary = {}
    var collision_found := false

    for i in range(128):
        var domain := "collision-probe-%d" % i
        var value := Seed.derive_seed(20261128, domain)

        if seen.has(value):
            collision_found = true

        seen[value] = true

    _check(
        not collision_found,
        "128 sampled domain identities are distinct"
    )


func _test_int64_boundaries() -> void:
    var minimum: int = -9223372036854775807 - 1
    var maximum: int = 9223372036854775807

    var min_seed := Seed.derive_seed(minimum, "terrain")
    var max_seed := Seed.derive_seed(maximum, "terrain")

    _check(
        min_seed >= 0 and min_seed < (1 << Seed.SEED_BITS),
        "minimum int64 master seed produces valid identity"
    )

    _check(
        max_seed >= 0 and max_seed < (1 << Seed.SEED_BITS),
        "maximum int64 master seed produces valid identity"
    )

    _check(
        min_seed == Seed.derive_seed(minimum, "terrain"),
        "minimum int64 master seed remains deterministic"
    )

    _check(
        max_seed == Seed.derive_seed(maximum, "terrain"),
        "maximum int64 master seed remains deterministic"
    )


func _test_noise_signed_distribution() -> void:
    var positive_found := false
    var negative_found := false
    var all_in_range := true

    for i in range(128):
        var domain := "noise-probe-%d" % i
        var value: Variant = Seed.derive_noise_seed(20261128, domain)

        if value != null and int(value) >= 0:
            positive_found = true
        elif value != null:
            negative_found = true

        if value == null or int(value) < -2147483648 or int(value) > 2147483647:
            all_in_range = false

    _check(positive_found, "32-bit noise derivation produces positive values")
    _check(negative_found, "32-bit noise derivation produces negative values")
    _check(all_in_range, "all sampled noise seeds fit signed int32")


func _test_negative_master_seed() -> void:
    var first := Seed.derive_seed(-20261128, "terrain")
    var second := Seed.derive_seed(-20261128, "terrain")

    _check(
        first >= 0 and first < (1 << Seed.SEED_BITS),
        "negative master seed produces valid identity"
    )

    _check(first == second, "negative master seed remains deterministic")
