extends Node3D
## Map editor root. Orchestrates GridMap, camera, and input routing.

var _grid_map: GridMap
var _camera: Camera3D
var _tile_painter: TilePainter
var _map_serializer: MapSerializer

var _painting: bool = false
var _erasing: bool = false
var _last_painted_cell: Vector3i = Vector3i(-1, -1, -1)
var _last_erased_cell: Vector3i = Vector3i(-1, -1, -1)

var _save_dialog: FileDialog
var _load_dialog: FileDialog

const MAPS_DIR: String = "res://maps/"


func _ready() -> void:
	_grid_map = $GridMap as GridMap
	assert(_grid_map != null, "MapEditor: GridMap node not found")

	# Build and assign the MeshLibrary at runtime (R-004).
	var library: MeshLibrary = MeshLibraryBuilder.build_library()
	_grid_map.mesh_library = library

	# Cache camera reference for raycasting.
	_camera = $CameraPivot/CameraArm/Camera3D as Camera3D
	assert(_camera != null, "MapEditor: Camera3D node not found")

	# Initialize TilePainter.
	_tile_painter = TilePainter.new()
	_tile_painter.init(_grid_map, _camera)

	# Initialize MapSerializer.
	_map_serializer = MapSerializer.new()
	_map_serializer.load_failed.connect(_on_load_failed)

	# Ensure maps directory exists.
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MAPS_DIR))

	# Wire Save/Load buttons.
	var save_button: Button = $UI/MarginContainer/HBoxContainer/SaveButton as Button
	var load_button: Button = $UI/MarginContainer/HBoxContainer/LoadButton as Button
	assert(save_button != null, "MapEditor: SaveButton not found")
	assert(load_button != null, "MapEditor: LoadButton not found")
	save_button.pressed.connect(_on_save_pressed)
	load_button.pressed.connect(_on_load_pressed)

	# Create file dialogs.
	_save_dialog = FileDialog.new()
	_save_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_save_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_save_dialog.add_filter("*.json", "Map Files")
	_save_dialog.current_dir = ProjectSettings.globalize_path(MAPS_DIR)
	_save_dialog.title = "Save Map"
	_save_dialog.size = Vector2i(800, 500)
	_save_dialog.file_selected.connect(_on_save_file_selected)
	add_child(_save_dialog)

	_load_dialog = FileDialog.new()
	_load_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_load_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_load_dialog.add_filter("*.json", "Map Files")
	_load_dialog.current_dir = ProjectSettings.globalize_path(MAPS_DIR)
	_load_dialog.title = "Load Map"
	_load_dialog.size = Vector2i(800, 500)
	_load_dialog.file_selected.connect(_on_load_file_selected)
	add_child(_load_dialog)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_painting = mb.pressed
			if _painting:
				_last_painted_cell = Vector3i(-1, -1, -1)
				_try_paint(mb.position)
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_erasing = mb.pressed
			if _erasing:
				_last_erased_cell = Vector3i(-1, -1, -1)
				_try_erase(mb.position)

	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if _painting:
			_try_paint(mm.position)
		elif _erasing:
			_try_erase(mm.position)


func _try_paint(screen_pos: Vector2) -> void:
	var cell: Vector3i = _tile_painter.screen_to_grid_cell(screen_pos)
	if cell == _last_painted_cell:
		return
	_last_painted_cell = cell
	_tile_painter.paint_at(cell)


func _try_erase(screen_pos: Vector2) -> void:
	var cell: Vector3i = _tile_painter.screen_to_grid_cell(screen_pos)
	if cell == _last_erased_cell:
		return
	_last_erased_cell = cell
	_tile_painter.erase_at(cell)


func _on_save_pressed() -> void:
	_save_dialog.popup_centered()


func _on_load_pressed() -> void:
	_load_dialog.popup_centered()


func _on_save_file_selected(path: String) -> void:
	_map_serializer.save_map(_grid_map, path)


func _on_load_file_selected(path: String) -> void:
	_map_serializer.load_map(_grid_map, path)


func _on_load_failed(path: String, error: String) -> void:
	push_error("MapEditor: Load failed for '%s': %s" % [path, error])
