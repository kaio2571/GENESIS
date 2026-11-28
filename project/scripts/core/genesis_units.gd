extends RefCounted
class_name GenesisUnits
## GENESIS physical-unit contract.
## Do not apply a global scale transform to compensate for incorrect asset dimensions.

const METERS_PER_GU: float = 1.0
const SECONDS_PER_TIME_UNIT: float = 1.0
const KILOGRAMS_PER_MASS_UNIT: float = 1.0

const GRAVITY_M_S2: float = 9.80665
const STANDARD_TERRAIN_SIZE_M: float = 256.0
const STANDARD_TERRAIN_CELLS: int = 128
const STANDARD_TERRAIN_CELL_SIZE_M: float = 2.0

const PHYSICS_TICK_HZ: int = 60
const PHYSICS_DELTA_S: float = 1.0 / float(PHYSICS_TICK_HZ)
const ECOLOGY_BASE_TICK_S: float = 1.0

static func meters_to_gu(meters: float) -> float:
    return meters / METERS_PER_GU

static func gu_to_meters(gu: float) -> float:
    return gu * METERS_PER_GU

static func km_to_meters(kilometers: float) -> float:
    return kilometers * 1000.0

static func km2_to_m2(square_kilometers: float) -> float:
    return square_kilometers * 1000000.0

static func mm_per_hour_to_m_per_second(mm_per_hour: float) -> float:
    return (mm_per_hour / 1000.0) / 3600.0

static func celsius_to_kelvin(celsius: float) -> float:
    return celsius + 273.15

static func kelvin_to_celsius(kelvin: float) -> float:
    return kelvin - 273.15
