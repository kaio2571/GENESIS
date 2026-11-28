extends RefCounted
class_name GenesisSpatial
## Shared spatial contract for GENESIS.
## X/Z are horizontal axes. Y is vertical and is not represented by this grid.

const INVALID_INDEX := Vector2i(-1, -1)

## Minimum X/Z corner of the world, in metres.
var world_origin_xz_m: Vector2

## Physical world dimensions along X/Z, in metres.
var world_size_xz_m: Vector2

## Number of cells along X/Z.
var cells_xz: Vector2i


func _init(
    origin_xz_m: Vector2 = Vector2(-128.0, -128.0),
    size_xz_m: Vector2 = Vector2(256.0, 256.0),
    cell_counts_xz: Vector2i = Vector2i(128, 128)
) -> void:
    world_origin_xz_m = origin_xz_m
    world_size_xz_m = size_xz_m
    cells_xz = cell_counts_xz


func is_valid() -> bool:
    return (
        is_finite(world_origin_xz_m.x)
        and is_finite(world_origin_xz_m.y)
        and is_finite(world_size_xz_m.x)
        and is_finite(world_size_xz_m.y)
        and world_size_xz_m.x > 0.0
        and world_size_xz_m.y > 0.0
        and cells_xz.x > 0
        and cells_xz.y > 0
    )


func get_cell_size_xz_m() -> Vector2:
    if not is_valid():
        return Vector2.ZERO

    return Vector2(
        world_size_xz_m.x / float(cells_xz.x),
        world_size_xz_m.y / float(cells_xz.y)
    )


func get_world_max_xz_m() -> Vector2:
    return world_origin_xz_m + world_size_xz_m


func contains_world_position(world_xz_m: Vector2) -> bool:
    if not is_valid():
        return false

    var world_max := get_world_max_xz_m()

    return (
        world_xz_m.x >= world_origin_xz_m.x
        and world_xz_m.y >= world_origin_xz_m.y
        and world_xz_m.x <= world_max.x
        and world_xz_m.y <= world_max.y
    )


## Returns the grid vertex at or immediately below the world position.
## Preserves floor-based indexing used by legacy grid consumers.
## The maximum world boundary maps to the final vertex.
func world_to_vertex_floor(world_xz_m: Vector2) -> Vector2i:
    if not contains_world_position(world_xz_m):
        return INVALID_INDEX

    var cell_size := get_cell_size_xz_m()
    var local_position := world_xz_m - world_origin_xz_m

    return Vector2i(
        clampi(floori(local_position.x / cell_size.x), 0, cells_xz.x),
        clampi(floori(local_position.y / cell_size.y), 0, cells_xz.y)
    )


## Returns the containing cell. The maximum world boundary maps to the
## final cell. Returns INVALID_INDEX when outside the world.
func world_to_cell(world_xz_m: Vector2) -> Vector2i:
    if not contains_world_position(world_xz_m):
        return INVALID_INDEX

    var cell_size := get_cell_size_xz_m()
    var local_position := world_xz_m - world_origin_xz_m

    return Vector2i(
        clampi(floori(local_position.x / cell_size.x), 0, cells_xz.x - 1),
        clampi(floori(local_position.y / cell_size.y), 0, cells_xz.y - 1)
    )


## Returns the nearest grid vertex. Vertex indices range from zero
## through the cell count, inclusive. Returns INVALID_INDEX outside.
func world_to_vertex(world_xz_m: Vector2) -> Vector2i:
    if not contains_world_position(world_xz_m):
        return INVALID_INDEX

    var cell_size := get_cell_size_xz_m()
    var local_position := world_xz_m - world_origin_xz_m

    return Vector2i(
        clampi(roundi(local_position.x / cell_size.x), 0, cells_xz.x),
        clampi(roundi(local_position.y / cell_size.y), 0, cells_xz.y)
    )


func is_cell_valid(cell: Vector2i) -> bool:
    return (
        is_valid()
        and cell.x >= 0
        and cell.y >= 0
        and cell.x < cells_xz.x
        and cell.y < cells_xz.y
    )


func is_vertex_valid(vertex: Vector2i) -> bool:
    return (
        is_valid()
        and vertex.x >= 0
        and vertex.y >= 0
        and vertex.x <= cells_xz.x
        and vertex.y <= cells_xz.y
    )


## Returns null for an invalid cell index.
func cell_to_world_center(cell: Vector2i) -> Variant:
    if not is_cell_valid(cell):
        return null

    var cell_size := get_cell_size_xz_m()

    return world_origin_xz_m + Vector2(
        (float(cell.x) + 0.5) * cell_size.x,
        (float(cell.y) + 0.5) * cell_size.y
    )


## Returns null for an invalid vertex index.
func vertex_to_world(vertex: Vector2i) -> Variant:
    if not is_vertex_valid(vertex):
        return null

    var cell_size := get_cell_size_xz_m()

    return world_origin_xz_m + Vector2(
        float(vertex.x) * cell_size.x,
        float(vertex.y) * cell_size.y
    )
