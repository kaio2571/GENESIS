extends RefCounted
class_name TerrainFixtures

static func plane(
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
