class_name MapSerializer
extends RefCounted
## Saves and loads map data as JSON files.
## V2 format with tile set identity per cell. V1 auto-migration supported.
## See research.md R-004 and data-model.md for format specification.

signal map_saved(path: String)
signal map_loaded(path: String)
signal load_failed(path: String, error: String)
signal map_migrated(path: String, from_version: int)

const CURRENT_VERSION: int = 2


func save_map(grid_map: GridMap, tile_set_manager: TileSetManager, path: String) -> Error:
	var cells_array: Array[Dictionary] = []

	for cell_pos: Vector3i in tile_set_manager.cell_sets:
		var ts_name: String = tile_set_manager.cell_sets[cell_pos]
		cells_array.append({
			"x": cell_pos.x,
			"y": cell_pos.y,
			"z": cell_pos.z,
			"tile_set": ts_name,
		})

	var map_data: Dictionary = {
		"version": CURRENT_VERSION,
		"cell_size": {
			"x": grid_map.cell_size.x,
			"y": grid_map.cell_size.y,
			"z": grid_map.cell_size.z,
		},
		"tile_sets": tile_set_manager.get_tile_set_names(),
		"cells": cells_array,
	}

	var json_string: String = JSON.stringify(map_data, "  ")
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		var err: Error = FileAccess.get_open_error()
		push_error("MapSerializer: Failed to open file for writing: %s (error %d)" % [path, err])
		return err

	file.store_string(json_string)
	file.close()
	map_saved.emit(path)
	return OK


func load_map(grid_map: GridMap, tile_set_manager: TileSetManager, path: String) -> Error:
	if not validate_map_file(path):
		return ERR_INVALID_DATA

	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		var err: Error = FileAccess.get_open_error()
		var msg: String = "Failed to open file for reading: %s (error %d)" % [path, err]
		push_error("MapSerializer: %s" % msg)
		load_failed.emit(path, msg)
		return err

	var json_string: String = file.get_as_text()
	file.close()

	var json: JSON = JSON.new()
	var parse_err: Error = json.parse(json_string)
	if parse_err != OK:
		var msg: String = "JSON parse error at line %d: %s" % [json.get_error_line(), json.get_error_message()]
		push_error("MapSerializer: %s" % msg)
		load_failed.emit(path, msg)
		return parse_err

	var map_data: Dictionary = json.data as Dictionary
	var version: int = int(map_data["version"])

	grid_map.clear()
	tile_set_manager.cell_sets.clear()

	var cells: Array = map_data["cells"] as Array
	var seen_positions: Dictionary = {}

	if version == 1:
		# V1 migration: all cells belong to "basic_cube" (research.md R-004).
		for cell_data: Variant in cells:
			var cd: Dictionary = cell_data as Dictionary
			var pos: Vector3i = Vector3i(int(cd["x"]), int(cd["y"]), int(cd["z"]))
			if seen_positions.has(pos):
				push_error("MapSerializer: Duplicate cell position %s — last-write-wins" % str(pos))
			seen_positions[pos] = true
			tile_set_manager.cell_sets[pos] = TileSetManager.BASIC_CUBE_NAME

		map_migrated.emit(path, 1)

	else:
		# V2 format: read tile_set per cell.
		var available_sets: Array[String] = tile_set_manager.get_tile_set_names()
		for cell_data: Variant in cells:
			var cd: Dictionary = cell_data as Dictionary
			var pos: Vector3i = Vector3i(int(cd["x"]), int(cd["y"]), int(cd["z"]))
			var ts_name: String = cd.get("tile_set", TileSetManager.BASIC_CUBE_NAME) as String

			if seen_positions.has(pos):
				push_error("MapSerializer: Duplicate cell position %s — last-write-wins" % str(pos))
			seen_positions[pos] = true

			if ts_name not in available_sets:
				push_error("MapSerializer: Missing tile set '%s' for cell %s" % [ts_name, str(pos)])
				continue

			tile_set_manager.cell_sets[pos] = ts_name

	# Recalculate all bitmasks and update GridMap visuals.
	tile_set_manager.recalculate_all()

	map_loaded.emit(path)
	return OK


func validate_map_file(path: String) -> bool:
	if not FileAccess.file_exists(path):
		var msg: String = "File does not exist: %s" % path
		push_error("MapSerializer: %s" % msg)
		load_failed.emit(path, msg)
		return false

	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		var msg: String = "Cannot open file: %s" % path
		push_error("MapSerializer: %s" % msg)
		load_failed.emit(path, msg)
		return false

	var json_string: String = file.get_as_text()
	file.close()

	var json: JSON = JSON.new()
	if json.parse(json_string) != OK:
		var msg: String = "Invalid JSON in file: %s" % path
		push_error("MapSerializer: %s" % msg)
		load_failed.emit(path, msg)
		return false

	var data: Variant = json.data
	if not data is Dictionary:
		var msg: String = "Root element is not a dictionary: %s" % path
		push_error("MapSerializer: %s" % msg)
		load_failed.emit(path, msg)
		return false

	var map_data: Dictionary = data as Dictionary

	# Version check.
	if not map_data.has("version"):
		var msg: String = "Missing 'version' field: %s" % path
		push_error("MapSerializer: %s" % msg)
		load_failed.emit(path, msg)
		return false

	var version: int = int(map_data["version"])
	if version < 1 or version > CURRENT_VERSION:
		var msg: String = "Unsupported version %d in file: %s" % [version, path]
		push_error("MapSerializer: %s" % msg)
		load_failed.emit(path, msg)
		return false

	# Cell size check.
	if map_data.has("cell_size"):
		var cs: Dictionary = map_data["cell_size"] as Dictionary
		for axis: String in ["x", "y", "z"]:
			if cs.has(axis) and float(cs[axis]) <= 0.0:
				var msg: String = "cell_size.%s must be positive: %s" % [axis, path]
				push_error("MapSerializer: %s" % msg)
				load_failed.emit(path, msg)
				return false

	# Cells array check.
	if not map_data.has("cells"):
		var msg: String = "Missing 'cells' field: %s" % path
		push_error("MapSerializer: %s" % msg)
		load_failed.emit(path, msg)
		return false

	if not map_data["cells"] is Array:
		var msg: String = "'cells' is not an array: %s" % path
		push_error("MapSerializer: %s" % msg)
		load_failed.emit(path, msg)
		return false

	return true
