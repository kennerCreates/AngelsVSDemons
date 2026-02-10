class_name TileSetResource
extends RefCounted
## Data class holding a tile set's configuration: name, meshes, and bitmask assignments.
## See data-model.md TileSet entity and contracts/editor-api.md TileSetResource.

signal variant_assigned(bitmask: int, mesh_name: String)
signal variant_unassigned(bitmask: int)

var tile_set_name: String = ""
var source_folder: String = ""
var assignments: Dictionary = {}  # int → String (canonical bitmask → mesh name)
var meshes: Dictionary = {}  # String → Mesh
var item_id_offset: int = 0
var lookup_table: Dictionary = {}  # int → Array [item_id, orientation] (computed)


func save_to_file(dir_path: String) -> Error:
	var data: Dictionary = {
		"name": tile_set_name,
		"source_folder": source_folder,
		"assignments": {},
	}
	for bitmask: int in assignments:
		data["assignments"][str(bitmask)] = assignments[bitmask]

	var json_string: String = JSON.stringify(data, "  ")
	var file_path: String = dir_path.path_join(tile_set_name + ".json")
	var file: FileAccess = FileAccess.open(file_path, FileAccess.WRITE)
	if file == null:
		var err: Error = FileAccess.get_open_error()
		push_error("TileSetResource: Failed to save tile set '%s': %s (error %d)" % [tile_set_name, file_path, err])
		return err

	file.store_string(json_string)
	file.close()
	return OK


func load_from_file(file_path: String) -> Error:
	if not FileAccess.file_exists(file_path):
		push_error("TileSetResource: File does not exist: %s" % file_path)
		return ERR_FILE_NOT_FOUND

	var file: FileAccess = FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		var err: Error = FileAccess.get_open_error()
		push_error("TileSetResource: Failed to open file: %s (error %d)" % [file_path, err])
		return err

	var json_string: String = file.get_as_text()
	file.close()

	var json: JSON = JSON.new()
	var parse_err: Error = json.parse(json_string)
	if parse_err != OK:
		push_error("TileSetResource: JSON parse error in %s at line %d: %s" % [file_path, json.get_error_line(), json.get_error_message()])
		return parse_err

	var data: Variant = json.data
	if not data is Dictionary:
		push_error("TileSetResource: Root element is not a dictionary: %s" % file_path)
		return ERR_INVALID_DATA

	var dict: Dictionary = data as Dictionary

	if not dict.has("name") or not dict["name"] is String or (dict["name"] as String).is_empty():
		push_error("TileSetResource: Missing or empty 'name' field: %s" % file_path)
		return ERR_INVALID_DATA

	if not dict.has("source_folder") or not dict["source_folder"] is String:
		push_error("TileSetResource: Missing 'source_folder' field: %s" % file_path)
		return ERR_INVALID_DATA

	if not dict.has("assignments") or not dict["assignments"] is Dictionary:
		push_error("TileSetResource: Missing 'assignments' field: %s" % file_path)
		return ERR_INVALID_DATA

	tile_set_name = dict["name"] as String
	source_folder = dict["source_folder"] as String

	assignments.clear()
	var raw_assignments: Dictionary = dict["assignments"] as Dictionary
	for key: Variant in raw_assignments:
		var bitmask: int = int(key as String)
		if bitmask < 0 or bitmask > 255:
			push_error("TileSetResource: Invalid bitmask key %d in %s — skipped" % [bitmask, file_path])
			continue
		var mesh_name: String = raw_assignments[key] as String
		if mesh_name.is_empty():
			push_error("TileSetResource: Empty mesh name for bitmask %d in %s — skipped" % [bitmask, file_path])
			continue
		assignments[bitmask] = mesh_name

	return OK


func get_missing_bitmasks() -> Array[int]:
	var missing: Array[int] = []
	for canonical: int in AutoTiler.CANONICAL_BITMASKS:
		if not assignments.has(canonical):
			missing.append(canonical)
	return missing


func assign_mesh(bitmask: int, mesh_name: String) -> void:
	assignments[bitmask] = mesh_name
	variant_assigned.emit(bitmask, mesh_name)


func unassign_mesh(bitmask: int) -> void:
	assignments.erase(bitmask)
	variant_unassigned.emit(bitmask)
