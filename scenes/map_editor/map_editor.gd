extends Node3D
## Map editor root. Orchestrates GridMap, camera, tile sets, and input routing.

var _grid_map: GridMap
var _camera: Camera3D
var _tile_painter: TilePainter
var _tile_set_manager: TileSetManager
var _map_serializer: MapSerializer

var _painting: bool = false
var _erasing: bool = false
var _last_painted_cell: Vector3i = Vector3i(-1, -1, -1)
var _last_erased_cell: Vector3i = Vector3i(-1, -1, -1)

var _save_dialog: FileDialog
var _load_dialog: FileDialog
var _import_dialog: FileDialog
var _assignment_dialog: AcceptDialog
var _pending_tile_set: TileSetResource
var _palette_container: VBoxContainer
var _palette_buttons: Dictionary = {}  # String → Button

const MAPS_DIR: String = "res://maps/"


func _ready() -> void:
	_grid_map = $GridMap as GridMap
	assert(_grid_map != null, "MapEditor: GridMap node not found")

	# Cache camera reference for raycasting.
	_camera = $CameraPivot/CameraArm/Camera3D as Camera3D
	assert(_camera != null, "MapEditor: Camera3D node not found")

	# Initialize TileSetManager — builds MeshLibrary with basic_cube tile set.
	_tile_set_manager = TileSetManager.new()
	_tile_set_manager.init(_grid_map)
	_tile_set_manager.load_tile_set_definitions()

	# Initialize TilePainter with TileSetManager for auto-tile delegation.
	_tile_painter = TilePainter.new()
	_tile_painter.init(_grid_map, _camera, _tile_set_manager)

	# Initialize MapSerializer.
	_map_serializer = MapSerializer.new()
	_map_serializer.load_failed.connect(_on_load_failed)
	_map_serializer.map_migrated.connect(_on_map_migrated)

	# Ensure maps directory exists.
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MAPS_DIR))

	# Wire Save/Load buttons.
	var save_button: Button = $UI/MarginContainer/HBoxContainer/SaveButton as Button
	var load_button: Button = $UI/MarginContainer/HBoxContainer/LoadButton as Button
	assert(save_button != null, "MapEditor: SaveButton not found")
	assert(load_button != null, "MapEditor: LoadButton not found")
	var import_button: Button = $UI/MarginContainer/HBoxContainer/ImportButton as Button
	assert(import_button != null, "MapEditor: ImportButton not found")
	save_button.pressed.connect(_on_save_pressed)
	load_button.pressed.connect(_on_load_pressed)
	import_button.pressed.connect(_on_import_pressed)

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

	# Import tile set dialog (folder of .res files).
	_import_dialog = FileDialog.new()
	_import_dialog.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	_import_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_import_dialog.title = "Import Tile Set (folder of .res files)"
	_import_dialog.current_dir = ProjectSettings.globalize_path("res://assets/tile_sets/")
	_import_dialog.size = Vector2i(800, 500)
	_import_dialog.dir_selected.connect(_on_import_folder_selected)
	add_child(_import_dialog)

	# Tile assignment dialog.
	_assignment_dialog = preload("res://scenes/map_editor/tile_assignment_dialog.tscn").instantiate()
	_assignment_dialog.assignment_confirmed.connect(_on_assignment_confirmed)
	_assignment_dialog.assignment_cancelled.connect(_on_assignment_cancelled)
	add_child(_assignment_dialog)

	# Tile palette (left side panel).
	_palette_container = $UI/PalettePanel/PaletteScroll/PaletteList as VBoxContainer
	assert(_palette_container != null, "MapEditor: PaletteList not found")
	_tile_set_manager.tile_set_imported.connect(_on_tile_set_imported)
	_rebuild_palette()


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
	_map_serializer.save_map(_grid_map, _tile_set_manager, path)


func _on_load_file_selected(path: String) -> void:
	_map_serializer.load_map(_grid_map, _tile_set_manager, path)
	_rebuild_palette()


func _on_import_pressed() -> void:
	_import_dialog.popup_centered()


func _on_import_folder_selected(path: String) -> void:
	_pending_tile_set = _tile_set_manager.import_tile_set(path)
	if _pending_tile_set == null:
		push_error("MapEditor: Failed to import tile set from '%s'" % path)
		return

	var default_name: String = path.get_file()
	var meshes: Array[Dictionary] = []
	for mesh_name: String in _pending_tile_set.meshes:
		meshes.append({"name": mesh_name, "mesh": _pending_tile_set.meshes[mesh_name]})

	_assignment_dialog.open(meshes, _pending_tile_set, default_name)


func _on_assignment_confirmed(tile_set: TileSetResource) -> void:
	if _tile_set_manager.tile_sets.has(tile_set.tile_set_name):
		# Re-import: update existing tile set in-place.
		_tile_set_manager.reimport_tile_set(tile_set)
	else:
		_tile_set_manager.register_tile_set(tile_set)
	tile_set.save_to_file(ProjectSettings.globalize_path("res://assets/tile_sets/"))


func _on_assignment_cancelled() -> void:
	_pending_tile_set = null


func _on_tile_set_imported(_ts_name: String) -> void:
	_rebuild_palette()


func _rebuild_palette() -> void:
	for child: Node in _palette_container.get_children():
		child.queue_free()
	_palette_buttons.clear()

	for ts_name: String in _tile_set_manager.get_tile_set_names():
		var btn: Button = Button.new()
		btn.text = ts_name
		btn.toggle_mode = true
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.button_pressed = (ts_name == _tile_set_manager.active_tile_set)
		btn.pressed.connect(_on_palette_select.bind(ts_name))
		_palette_container.add_child(btn)
		_palette_buttons[ts_name] = btn


func _on_palette_select(ts_name: String) -> void:
	_tile_set_manager.set_active(ts_name)
	for btn_name: String in _palette_buttons:
		(_palette_buttons[btn_name] as Button).button_pressed = (btn_name == ts_name)


func _on_map_migrated(path: String, from_version: int) -> void:
	print("MapEditor: Map '%s' auto-migrated from V%d to V%d" % [path, from_version, MapSerializer.CURRENT_VERSION])


func _on_load_failed(path: String, error: String) -> void:
	push_error("MapEditor: Load failed for '%s': %s" % [path, error])
