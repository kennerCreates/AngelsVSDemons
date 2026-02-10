class_name TileSetImporter
extends RefCounted
## Handles the .glb import pipeline: loading, mesh extraction, and validation.
## See research.md R-001 and contracts/editor-api.md TileSetImporter.

const ASSETS_DIR: String = "res://assets/tile_sets/"


static func load_glb(path: String) -> Array[Dictionary]:
	var meshes: Array[Dictionary] = []

	var gltf_doc: GLTFDocument = GLTFDocument.new()
	var gltf_state: GLTFState = GLTFState.new()

	var err: Error = gltf_doc.append_from_file(path, gltf_state)
	if err != OK:
		push_error("TileSetImporter: Failed to load .glb file: %s (error %d)" % [path, err])
		return meshes

	var root: Node = gltf_doc.generate_scene(gltf_state)
	if root == null:
		push_error("TileSetImporter: Failed to generate scene from .glb: %s" % path)
		return meshes

	_collect_meshes(root, meshes)
	root.queue_free()

	if meshes.is_empty():
		push_error("TileSetImporter: No MeshInstance3D nodes found in .glb: %s" % path)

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


static func copy_glb_to_assets(source_path: String) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ASSETS_DIR))

	var file_name: String = source_path.get_file()
	var dest_path: String = ASSETS_DIR.path_join(file_name)
	var global_dest: String = ProjectSettings.globalize_path(dest_path)
	var global_source: String = source_path

	# If source is already a res:// path, globalize it.
	if source_path.begins_with("res://"):
		global_source = ProjectSettings.globalize_path(source_path)

	var err: Error = DirAccess.copy_absolute(global_source, global_dest)
	if err != OK:
		push_error("TileSetImporter: Failed to copy .glb to assets: %s → %s (error %d)" % [source_path, global_dest, err])
		return ""

	return dest_path


# -- Private helpers ----------------------------------------------------------

static func _collect_meshes(node: Node, meshes: Array[Dictionary]) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh != null:
			meshes.append({"name": mi.name, "mesh": mi.mesh})
		else:
			push_error("TileSetImporter: MeshInstance3D '%s' has null mesh — skipped" % mi.name)

	for child: Node in node.get_children():
		_collect_meshes(child, meshes)
