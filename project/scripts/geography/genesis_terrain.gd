extends RefCounted
class_name GenesisTerrain

## Deriva atributos geométricos de uma grade de elevação.
## A entrada e a saída usam ordem de vértices: index = z * width + x.
## X/Z são horizontais; Y representa elevação.

const MIN_GRID_CELLS := 2
const ASPECT_GRADIENT_EPSILON := 0.00000001
const TAU_VALUE := TAU


static func analyze(spatial, elevation_m: PackedFloat32Array) -> Dictionary:
    if spatial == null or not spatial.is_valid():
        return _failure("INVALID_SPATIAL")

    var cells: Vector2i = spatial.cells_xz
    var width := cells.x + 1
    var height := cells.y + 1

    if cells.x < MIN_GRID_CELLS or cells.y < MIN_GRID_CELLS:
        return _failure("GRID_TOO_SMALL")

    var expected_count := width * height
    if elevation_m.size() != expected_count:
        return _failure("ELEVATION_SIZE_MISMATCH")

    for value in elevation_m:
        if not is_finite(value):
            return _failure("NON_FINITE_ELEVATION")

    var spacing: Vector2 = spatial.get_cell_size_xz_m()
    if spacing.x <= 0.0 or spacing.y <= 0.0:
        return _failure("INVALID_SPACING")

    var gradient_x := PackedFloat32Array()
    var gradient_z := PackedFloat32Array()
    var slope_rad := PackedFloat32Array()
    var slope_percent := PackedFloat32Array()
    var aspect_rad := PackedFloat32Array()
    var normals := PackedVector3Array()
    var valid_mask := PackedByteArray()
    var aspect_valid_mask := PackedByteArray()

    gradient_x.resize(expected_count)
    gradient_z.resize(expected_count)
    slope_rad.resize(expected_count)
    slope_percent.resize(expected_count)
    aspect_rad.resize(expected_count)
    normals.resize(expected_count)
    valid_mask.resize(expected_count)
    aspect_valid_mask.resize(expected_count)

    for z in range(height):
        for x in range(width):
            var index := z * width + x
            var dx: float
            var dz: float

            if x > 0 and x < width - 1 and z > 0 and z < height - 1:
                var a := _sample(elevation_m, width, x - 1, z - 1)
                var c := _sample(elevation_m, width, x + 1, z - 1)
                var d := _sample(elevation_m, width, x - 1, z)
                var f := _sample(elevation_m, width, x + 1, z)
                var g := _sample(elevation_m, width, x - 1, z + 1)
                var i := _sample(elevation_m, width, x + 1, z + 1)

                dx = ((c + 2.0 * f + i) - (a + 2.0 * d + g)) \
                    / (8.0 * spacing.x)

                var b := _sample(elevation_m, width, x, z - 1)
                var h := _sample(elevation_m, width, x, z + 1)

                dz = ((g + 2.0 * h + i) - (a + 2.0 * b + c)) \
                    / (8.0 * spacing.y)
            else:
                dx = _derivative_x(
                    elevation_m, width, x, z, spacing.x
                )
                dz = _derivative_z(
                    elevation_m, width, height, x, z, spacing.y
                )

            gradient_x[index] = dx
            gradient_z[index] = dz

            var gradient_length := sqrt(dx * dx + dz * dz)
            var slope := atan(gradient_length)

            slope_rad[index] = slope
            slope_percent[index] = gradient_length * 100.0

            normals[index] = Vector3(-dx, 1.0, -dz).normalized()
            valid_mask[index] = 1

            if gradient_length > ASPECT_GRADIENT_EPSILON:
                var angle := atan2(-dx, -dz)
                if angle < 0.0:
                    angle += TAU_VALUE

                aspect_rad[index] = angle
                aspect_valid_mask[index] = 1
            else:
                aspect_rad[index] = 0.0
                aspect_valid_mask[index] = 0

    return {
        "ok": true,
        "error": "",
        "grid_size": Vector2i(width, height),
        "spacing_xz_m": spacing,
        "elevation_m": elevation_m.duplicate(),
        "gradient_x": gradient_x,
        "gradient_z": gradient_z,
        "slope_rad": slope_rad,
        "slope_percent": slope_percent,
        "aspect_rad": aspect_rad,
        "surface_normals": normals,
        "valid_mask": valid_mask,
        "aspect_valid_mask": aspect_valid_mask
    }


static func _sample(
    values: PackedFloat32Array,
    width: int,
    x: int,
    z: int
) -> float:
    return values[z * width + x]


static func _derivative_x(
    values: PackedFloat32Array,
    width: int,
    x: int,
    z: int,
    spacing: float
) -> float:
    if x == 0:
        return (
            -3.0 * _sample(values, width, x, z)
            + 4.0 * _sample(values, width, x + 1, z)
            - _sample(values, width, x + 2, z)
        ) / (2.0 * spacing)

    if x == width - 1:
        return (
            3.0 * _sample(values, width, x, z)
            - 4.0 * _sample(values, width, x - 1, z)
            + _sample(values, width, x - 2, z)
        ) / (2.0 * spacing)

    return (
        _sample(values, width, x + 1, z)
        - _sample(values, width, x - 1, z)
    ) / (2.0 * spacing)


static func _derivative_z(
    values: PackedFloat32Array,
    width: int,
    height: int,
    x: int,
    z: int,
    spacing: float
) -> float:
    if z == 0:
        return (
            -3.0 * _sample(values, width, x, z)
            + 4.0 * _sample(values, width, x, z + 1)
            - _sample(values, width, x, z + 2)
        ) / (2.0 * spacing)

    if z == height - 1:
        return (
            3.0 * _sample(values, width, x, z)
            - 4.0 * _sample(values, width, x, z - 1)
            + _sample(values, width, x, z - 2)
        ) / (2.0 * spacing)

    return (
        _sample(values, width, x, z + 1)
        - _sample(values, width, x, z - 1)
    ) / (2.0 * spacing)


static func _failure(code: String) -> Dictionary:
    return {
        "ok": false,
        "error": code
    }
