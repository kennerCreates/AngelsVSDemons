class_name TileSetManager
extends RefCounted
## Manages loaded tile sets, the active selection, and the external cell→tile-set mapping.
## See contracts/editor-api.md TileSetManager and data-model.md GridMap Mapping.

signal tile_set_imported(tile_set_name: String)
signal tile_set_changed(tile_set_name: String)
signal tile_set_updated(tile_set_name: String)

const BASIC_CUBE_NAME: String = "basic_cube"
const BLOCK_SIZE: int = 15  # Item IDs reserved per tile set.

var tile_sets: Dictionary = {}  # String → TileSetResource
var active_tile_set: String = ""
var cell_sets: Dictionary = {}  # Vector3i → String

var _grid_map: GridMap
var _next_offset: int = 1  # Next available item_id_offset (0 = error placeholder).


func init(grid_map: GridMap) -> void:
	_grid_map = grid_map
	_register_basic_cube()
	active_tile_set = BASIC_CUBE_NAME


func paint_cell(cell: Vector3i) -> void:
	var current_set: String = cell_sets.get(cell, "")
	if current_set == active_tile_set:
		return  # Already painted with the same tile set.

	cell_sets[cell] = active_tile_set
	_update_cell(cell)
	_update_neighbors(cell)


func erase_cell(cell: Vector3i) -> void:
	if not cell_sets.has(cell):
		return
	cell_sets.erase(cell)
	_grid_map.set_cell_item(cell, GridMap.INVALID_CELL_ITEM)
	_update_neighbors(cell)


func recalculate_all() -> void:
	for cell: Vector3i in cell_sets:
		_update_cell(cell)


func rebuild_mesh_library() -> MeshLibrary:
	var sets_array: Array[TileSetResource] = []
	for ts_name: String in tile_sets:
		sets_array.append(tile_sets[ts_name])
	return MeshLibraryBuilder.build_library(sets_array)


func set_active(ts_name: String) -> void:
	assert(tile_sets.has(ts_name), "TileSetManager: Tile set '%s' not found" % ts_name)
	active_tile_set = ts_name
	tile_set_changed.emit(ts_name)


func get_active() -> TileSetResource:
	return tile_sets[active_tile_set]


func get_cell_tile_set(cell: Vector3i) -> String:
	return cell_sets.get(cell, "")


func get_tile_set_names() -> Array[String]:
	var names: Array[String] = []
	for ts_name: String in tile_sets:
		names.append(ts_name)
	return names


func register_tile_set(tile_set: TileSetResource) -> void:
	if tile_sets.has(tile_set.tile_set_name):
		push_error("TileSetManager: Duplicate tile set name '%s'" % tile_set.tile_set_name)
		return

	tile_set.item_id_offset = _next_offset
	_next_offset += BLOCK_SIZE

	tile_set.lookup_table = AutoTiler.build_lookup_table(tile_set)
	tile_sets[tile_set.tile_set_name] = tile_set

	# Rebuild MeshLibrary and assign to GridMap.
	_grid_map.mesh_library = rebuild_mesh_library()

	tile_set_imported.emit(tile_set.tile_set_name)


func import_tile_set(folder_path: String) -> TileSetResource:
	var meshes: Array[Dictionary] = TileSetImporter.load_res_folder(folder_path)
	if meshes.is_empty():
		return null

	var default_name: String = folder_path.get_file()

	# Re-import: if a tile set with this name already exists, reuse it with new meshes.
	var ts: TileSetResource
	if tile_sets.has(default_name):
		ts = tile_sets[default_name]
		ts.meshes.clear()
	else:
		ts = TileSetResource.new()
		ts.source_folder = default_name

	for entry: Dictionary in meshes:
		ts.meshes[entry["name"] as String] = entry["mesh"] as Mesh

	return ts


func reimport_tile_set(tile_set: TileSetResource) -> void:
	## Replaces an existing tile set's meshes/assignments in-place and recalculates.
	var ts_name: String = tile_set.tile_set_name
	assert(tile_sets.has(ts_name), "TileSetManager: Cannot re-import unknown tile set '%s'" % ts_name)

	tile_set.lookup_table = AutoTiler.build_lookup_table(tile_set)
	_grid_map.mesh_library = rebuild_mesh_library()

	# Recalculate all cells that use this tile set.
	for cell: Vector3i in cell_sets:
		if cell_sets[cell] == ts_name:
			_update_cell(cell)

	tile_set_updated.emit(ts_name)


func load_tile_set_definitions() -> void:
	## Loads previously saved tile set definitions from assets/tile_sets/*.json on startup.
	var dir_path: String = ProjectSettings.globalize_path("res://assets/tile_sets/")
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return

	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if file_name.ends_with(".json"):
			var ts: TileSetResource = TileSetResource.new()
			var err: Error = ts.load_from_file(dir_path.path_join(file_name))
			if err == OK and not tile_sets.has(ts.tile_set_name):
				# Load the .res meshes if the source folder exists.
				if not ts.source_folder.is_empty():
					var folder_path: String = dir_path.path_join(ts.source_folder)
					if DirAccess.dir_exists_absolute(folder_path):
						var meshes: Array[Dictionary] = TileSetImporter.load_res_folder(folder_path)
						for entry: Dictionary in meshes:
							ts.meshes[entry["name"] as String] = entry["mesh"] as Mesh
				register_tile_set(ts)
		file_name = dir.get_next()
	dir.list_dir_end()


# -- Private helpers ----------------------------------------------------------

func _register_basic_cube() -> void:
	var ts: TileSetResource = TileSetResource.new()
	ts.tile_set_name = BASIC_CUBE_NAME
	ts.source_folder = ""

	var cube: BoxMesh = BoxMesh.new()
	cube.size = Vector3(16.0, 16.0, 16.0)
	ts.meshes["cube"] = cube

	# Assign the single cube mesh to all 15 canonical bitmasks.
	for canonical: int in AutoTiler.CANONICAL_BITMASKS:
		ts.assignments[canonical] = "cube"

	register_tile_set(ts)


func _update_cell(cell: Vector3i) -> void:
	var ts_name: String = cell_sets[cell]
	var tile_set: TileSetResource = tile_sets[ts_name]
	var bitmask: int = AutoTiler.compute_bitmask(cell, cell_sets, ts_name)
	var variant: Array = AutoTiler.get_variant(bitmask, tile_set.lookup_table)
	_grid_map.set_cell_item(cell, variant[0], variant[1])


func _update_neighbors(cell: Vector3i) -> void:
	for neighbor: Vector3i in AutoTiler.get_affected_neighbors(cell):
		if cell_sets.has(neighbor):
			_update_cell(neighbor)
