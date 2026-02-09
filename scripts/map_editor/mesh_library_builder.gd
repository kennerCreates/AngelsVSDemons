class_name MeshLibraryBuilder
extends RefCounted
## Builds a MeshLibrary at runtime with a single BoxMesh land tile.
## See research.md R-004 for rationale.

const LAND_ITEM_ID: int = 0


static func build_library() -> MeshLibrary:
	var library: MeshLibrary = MeshLibrary.new()

	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(1.0, 1.0, 1.0)

	library.create_item(LAND_ITEM_ID)
	library.set_item_mesh(LAND_ITEM_ID, box)
	library.set_item_name(LAND_ITEM_ID, "land")

	return library
