class_name TileSetImporter
extends RefCounted
## Handles the .res ArrayMesh import pipeline: folder scanning, loading, and validation.
## See research.md R-002 and contracts/editor-api.md TileSetImporter.

const ASSETS_DIR: String = "res://assets/tile_sets/"


static func load_res_folder(folder_path: String) -> Array[Dictionary]:
	var meshes: Array[Dictionary] = []

	var dir: DirAccess = DirAccess.open(folder_path)
	if dir == null:
		push_error("TileSetImporter: Cannot open folder: %s" % folder_path)
		return meshes

	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".res"):
			var file_path: String = folder_path.path_join(file_name)
			var resource: Resource = ResourceLoader.load(file_path)
			if resource == null:
				push_error("TileSetImporter: Failed to load resource: %s — skipped" % file_path)
			elif resource is ArrayMesh:
				var mesh_name: String = file_name.get_basename()
				meshes.append({"name": mesh_name, "mesh": resource as ArrayMesh})
			else:
				push_error("TileSetImporter: Resource is not ArrayMesh (%s): %s — skipped" % [resource.get_class(), file_path])
		file_name = dir.get_next()
	dir.list_dir_end()

	if meshes.is_empty():
		push_error("TileSetImporter: No .res ArrayMesh files found in: %s" % folder_path)

	return meshes


static func validate_mesh_size(mesh: Mesh, cell_size: Vector3) -> bool:
	var aabb: AABB = mesh.get_aabb()
	return (
		aabb.size.x <= cell_size.x + 0.01
		and aabb.size.y <= cell_size.y + 0.01
		and aabb.size.z <= cell_size.z + 0.01
	)


static func get_size_warnings(meshes: Array[Dictionary], cell_size: Vector3) -> Array[String]:
	var warnings: Array[String] = []
	for entry: Dictionary in meshes:
		var mesh: Mesh = entry["mesh"] as Mesh
		if not validate_mesh_size(mesh, cell_size):
			var aabb: AABB = mesh.get_aabb()
			warnings.append(
				"Mesh '%s' exceeds cell size: AABB %.2f×%.2f×%.2f > cell %.0f×%.0f×%.0f" % [
					entry["name"], aabb.size.x, aabb.size.y, aabb.size.z,
					cell_size.x, cell_size.y, cell_size.z,
				]
			)
	return warnings
