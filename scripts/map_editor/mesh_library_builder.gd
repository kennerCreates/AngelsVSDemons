class_name MeshLibraryBuilder
extends RefCounted
## Builds a MeshLibrary at runtime from tile set resources.
## Extended for auto-tiling: error placeholder at ID 0, multi-tile-set support.
## See research.md R-004, R-005 and contracts/editor-api.md MeshLibraryBuilder.


static func build_library(tile_sets: Array[TileSetResource]) -> MeshLibrary:
	var library: MeshLibrary = MeshLibrary.new()

	# Item ID 0: error placeholder (magenta box) per research.md R-005.
	library.create_item(AutoTiler.ERROR_ITEM_ID)
	library.set_item_mesh(AutoTiler.ERROR_ITEM_ID, create_error_placeholder())
	library.set_item_name(AutoTiler.ERROR_ITEM_ID, "error_placeholder")
	# Offset by half height (12.8 / 2 = 6.4) to align bottom with Y=0.
	library.set_item_mesh_transform(AutoTiler.ERROR_ITEM_ID, Transform3D(Basis(), Vector3(0, 6.4, 0)))

	for tile_set: TileSetResource in tile_sets:
		add_tile_set_meshes(library, tile_set)

	return library


static func create_error_placeholder() -> Mesh:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(12.8, 12.8, 12.8)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color.MAGENTA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	box.material = mat
	return box


static func add_tile_set_meshes(library: MeshLibrary, tile_set: TileSetResource) -> void:
	for i: int in range(AutoTiler.CANONICAL_BITMASKS.size()):
		var canonical: int = AutoTiler.CANONICAL_BITMASKS[i]
		var item_id: int = tile_set.item_id_offset + i

		if tile_set.assignments.has(canonical):
			var mesh_name: String = tile_set.assignments[canonical]
			if tile_set.meshes.has(mesh_name):
				library.create_item(item_id)
				library.set_item_mesh(item_id, tile_set.meshes[mesh_name])
				library.set_item_name(item_id, "%s/%s" % [tile_set.tile_set_name, mesh_name])
				
				# If it's the basic cube, offset by half height (16 / 2 = 8).
				# Other meshes (from Blender) are assumed to have origin at bottom-center.
				if tile_set.tile_set_name == TileSetManager.BASIC_CUBE_NAME:
					library.set_item_mesh_transform(item_id, Transform3D(Basis(), Vector3(0, 8, 0)))
