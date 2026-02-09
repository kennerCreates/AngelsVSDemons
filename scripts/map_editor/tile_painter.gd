class_name TilePainter
extends RefCounted
## Handles mouse-to-grid raycasting, paint, and erase operations.
## See research.md R-001 (plane intersection) and R-002 (drag pattern).

signal tile_painted(cell: Vector3i)
signal tile_erased(cell: Vector3i)

const LAND_ITEM_ID: int = 0
const MAP_SIZE: int = 64

var _grid_map: GridMap
var _camera: Camera3D
var _ground_plane: Plane = Plane(Vector3.UP, 0.0)


func init(grid_map: GridMap, camera: Camera3D) -> void:
	_grid_map = grid_map
	_camera = camera


func screen_to_grid_cell(screen_pos: Vector2) -> Vector3i:
	var ray_origin: Vector3 = _camera.project_ray_origin(screen_pos)
	var ray_dir: Vector3 = _camera.project_ray_normal(screen_pos)

	var intersection: Variant = _ground_plane.intersects_ray(ray_origin, ray_dir)
	if intersection == null:
		return Vector3i(-1, -1, -1)

	var world_pos: Vector3 = intersection as Vector3
	var local_pos: Vector3 = _grid_map.to_local(world_pos)
	return _grid_map.local_to_map(local_pos)


func paint_at(cell: Vector3i) -> void:
	if not is_within_bounds(cell):
		return
	if _grid_map.get_cell_item(cell) != GridMap.INVALID_CELL_ITEM:
		return
	_grid_map.set_cell_item(cell, LAND_ITEM_ID)
	tile_painted.emit(cell)


func erase_at(cell: Vector3i) -> void:
	if not is_within_bounds(cell):
		return
	if _grid_map.get_cell_item(cell) == GridMap.INVALID_CELL_ITEM:
		return
	_grid_map.set_cell_item(cell, GridMap.INVALID_CELL_ITEM)
	tile_erased.emit(cell)


func is_within_bounds(cell: Vector3i) -> bool:
	return (
		cell.x >= 0 and cell.x < MAP_SIZE
		and cell.z >= 0 and cell.z < MAP_SIZE
		and cell.y == 0
	)
