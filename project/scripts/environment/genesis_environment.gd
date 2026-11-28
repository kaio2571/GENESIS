extends RefCounted
class_name GenesisEnvironment
## Initial environmental conditions derived from an explicit terrain surface.
## Temperature is stored in kelvin. Precipitation is an external forcing in m/s.
## This module does not simulate weather, soil water, humidity, or wind.

const GenesisUnits = preload("res://scripts/core/genesis_units.gd")

const SCHEMA := "GENESIS_ENVIRONMENT_V0_1"
const DEFAULT_REFERENCE_TEMPERATURE_K := 288.15
const DEFAULT_REFERENCE_ELEVATION_M := 0.0
const DEFAULT_LAPSE_RATE_K_PER_M := 0.0065
const DEFAULT_PRECIPITATION_MM_PER_HOUR := 0.0


static func initialize(
    spatial: GenesisSpatial,
    elevation_m: PackedFloat32Array,
    config: Dictionary = {}
) -> Dictionary:
    if spatial == null or not spatial.is_valid():
        return _failure("INVALID_SPATIAL")

    if spatial.cells_xz.x < 2 or spatial.cells_xz.y < 2:
        return _failure("GRID_TOO_SMALL")

    var width := spatial.cells_xz.x + 1
    var height := spatial.cells_xz.y + 1
    var expected_count := width * height

    if elevation_m.size() != expected_count:
        return _failure("ELEVATION_SIZE_MISMATCH")

    for value in elevation_m:
        if not is_finite(value):
            return _failure("NON_FINITE_ELEVATION")

    var reference_temperature_k := float(
        config.get("reference_temperature_k", DEFAULT_REFERENCE_TEMPERATURE_K)
    )
    var reference_elevation_m := float(
        config.get("reference_elevation_m", DEFAULT_REFERENCE_ELEVATION_M)
    )
    var lapse_rate_k_per_m := float(
        config.get("lapse_rate_k_per_m", DEFAULT_LAPSE_RATE_K_PER_M)
    )
    var precipitation_mm_per_hour := float(
        config.get(
            "precipitation_mm_per_hour",
            DEFAULT_PRECIPITATION_MM_PER_HOUR
        )
    )

    if not is_finite(reference_temperature_k) or reference_temperature_k <= 0.0:
        return _failure("INVALID_REFERENCE_TEMPERATURE")

    if not is_finite(reference_elevation_m):
        return _failure("INVALID_REFERENCE_ELEVATION")

    if not is_finite(lapse_rate_k_per_m):
        return _failure("INVALID_LAPSE_RATE")

    if (
        not is_finite(precipitation_mm_per_hour)
        or precipitation_mm_per_hour < 0.0
    ):
        return _failure("INVALID_PRECIPITATION")

    var temperature_k := PackedFloat32Array()
    temperature_k.resize(expected_count)

    var minimum_temperature_k := INF
    var maximum_temperature_k := -INF

    for index in range(expected_count):
        var temperature := reference_temperature_k \
            - lapse_rate_k_per_m * (
                float(elevation_m[index]) - reference_elevation_m
            )

        if not is_finite(temperature) or temperature <= 0.0:
            return _failure("NON_PHYSICAL_TEMPERATURE")

        temperature_k[index] = temperature
        minimum_temperature_k = minf(minimum_temperature_k, temperature)
        maximum_temperature_k = maxf(maximum_temperature_k, temperature)

    var precipitation_rate_m_s := (
        GenesisUnits.mm_per_hour_to_m_per_second(
            precipitation_mm_per_hour
        )
    )

    return {
        "ok": true,
        "error": "",
        "schema": SCHEMA,
        "grid_size": Vector2i(width, height),
        "temperature_k": temperature_k,
        "precipitation_rate_m_s": precipitation_rate_m_s,
        "temperature_min_k": minimum_temperature_k,
        "temperature_max_k": maximum_temperature_k,
        "reference_temperature_k": reference_temperature_k,
        "reference_elevation_m": reference_elevation_m,
        "lapse_rate_k_per_m": lapse_rate_k_per_m,
        "precipitation_input_mm_per_hour": precipitation_mm_per_hour,
        "provenance": {
            "temperature_model": "linear_environmental_lapse_rate",
            "precipitation_model": "uniform_external_forcing",
            "terrain_source": "caller_supplied_elevation_m",
            "weather_simulation": false,
            "soil_moisture_simulation": false
        }
    }


static func _failure(code: String) -> Dictionary:
    return {
        "ok": false,
        "error": code
    }
