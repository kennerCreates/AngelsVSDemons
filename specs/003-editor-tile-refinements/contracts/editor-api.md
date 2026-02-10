# Editor API Contracts: Editor Tile Refinements

**Feature**: 003-editor-tile-refinements
**Date**: 2026-02-10

This document describes API contract changes relative to the 002-auto-tiling baseline. Only modified signatures and behaviors are listed.

## TileSetImporter (rewrite)

**Old class**: Handled `.glb` import via `GLTFDocument`.
**New class**: Handles `.res` ArrayMesh loading from a folder.

### Removed Methods
- `load_glb(path: String) -> Array[Dictionary]` — replaced by `load_res_folder()`
- `copy_glb_to_assets(source_path: String) -> String` — no longer needed (.res files already in assets/)
- `_collect_meshes(node: Node, meshes: Array[Dictionary])` — no longer needed (no scene graph)

### New/Modified Methods

```gdscript
static func load_res_folder(folder_path: String) -> Array[Dictionary]
```
- **Input**: Absolute path to a folder containing `.res` files.
- **Output**: `Array[Dictionary]` where each entry is `{"name": String, "mesh": Mesh}`.
- **Behavior**:
  1. Open folder with `DirAccess`.
  2. Iterate files, filtering for `.res` extension.
  3. Load each with `ResourceLoader.load()`.
  4. Check if loaded resource `is ArrayMesh`; skip with `push_error()` if not.
  5. Mesh name = file name without `.res` extension.
- **Error handling**: Returns empty array if folder cannot be opened. Skips individual bad files with warnings.

```gdscript
static func validate_mesh_size(mesh: Mesh, cell_size: Vector3) -> bool
```
- **Unchanged** — works with any `Mesh` type (ArrayMesh inherits from Mesh).

```gdscript
static func get_size_warnings(meshes: Array[Dictionary], cell_size: Vector3) -> Array[String]
```
- **Unchanged**.

## TileSetResource (modified)

### Field Changes

```gdscript
# Old:
var source_glb: String = ""

# New:
var source_folder: String = ""
```

### save_to_file() Changes

```gdscript
# Old JSON key:
"source_glb": source_glb

# New JSON key:
"source_folder": source_folder
```

### load_from_file() Changes

```gdscript
# Old validation:
if not dict.has("source_glb") or not dict["source_glb"] is String:

# New validation:
if not dict.has("source_folder") or not dict["source_folder"] is String:
```

No other field or method changes.

## TileSetManager (modified)

### import_tile_set() Signature Change

```gdscript
# Old:
func import_tile_set(glb_path: String) -> TileSetResource

# New:
func import_tile_set(folder_path: String) -> TileSetResource
```

- **Behavior change**: Calls `TileSetImporter.load_res_folder(folder_path)` instead of `TileSetImporter.load_glb()`.
- Derives `default_name` from the folder name (last path component) instead of the `.glb` basename.
- Sets `ts.source_folder = folder_name` instead of `ts.source_glb`.
- No longer calls `TileSetImporter.copy_glb_to_assets()`.

### load_tile_set_definitions() Changes

```gdscript
# Old: Load meshes from .glb file
var glb_path: String = dir_path.path_join(ts.source_glb)
if FileAccess.file_exists(glb_path):
    var meshes: Array[Dictionary] = TileSetImporter.load_glb(glb_path)

# New: Load meshes from .res subfolder
var folder_path: String = dir_path.path_join(ts.source_folder)
var folder_dir: DirAccess = DirAccess.open(folder_path)
if folder_dir != null:
    var meshes: Array[Dictionary] = TileSetImporter.load_res_folder(folder_path)
```

### _register_basic_cube() Changes

```gdscript
# Old:
cube.size = Vector3(1.0, 1.0, 1.0)

# New:
cube.size = Vector3(16.0, 16.0, 16.0)
```

## MapEditor (map_editor.gd) (modified)

### Import Dialog Changes

```gdscript
# Old:
_import_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
_import_dialog.add_filter("*.glb", "glTF Binary Files")
_import_dialog.title = "Import Tile Set (.glb)"
_import_dialog.file_selected.connect(_on_import_file_selected)

# New:
_import_dialog.file_mode = FileDialog.FILE_MODE_OPEN_DIR
_import_dialog.title = "Import Tile Set (folder of .res files)"
_import_dialog.dir_selected.connect(_on_import_folder_selected)
```

### Handler Rename

```gdscript
# Old:
func _on_import_file_selected(path: String) -> void

# New:
func _on_import_folder_selected(path: String) -> void
```

Behavior is the same: calls `_tile_set_manager.import_tile_set(path)` with the selected path.

## MeshLibraryBuilder (modified)

### create_error_placeholder() Size Change

```gdscript
# Old:
box.size = Vector3(0.8, 0.8, 0.8)

# New:
box.size = Vector3(12.8, 12.8, 12.8)
```

## EditorCamera (modified)

### Export Property Changes

```gdscript
# Old:
@export var pan_speed: float = 20.0
@export var zoom_min: float = 5.0
@export var zoom_max: float = 40.0

# New:
@export var pan_speed: float = 320.0
@export var zoom_min: float = 80.0
@export var zoom_max: float = 640.0
```

## Unchanged Classes

The following classes require **no changes**:
- **AutoTiler** — Pure bitmask logic, no size dependencies.
- **TilePainter** — Ground plane at Y=0 remains correct with `cell_center_y = false`.
- **MapSerializer** — Uses grid indices, not world coordinates. V2 format unchanged.
- **TileAssignmentDialog** — Receives meshes and TileSetResource; agnostic to mesh source format.

## Signal Summary

No new signals added. All existing signals unchanged:
- `tile_set_imported(tile_set_name: String)` — past tense ✓
- `tile_set_changed(tile_set_name: String)` — past tense ✓
- `tile_set_updated(tile_set_name: String)` — past tense ✓
- `variant_assigned(bitmask: int, mesh_name: String)` — past tense ✓
- `variant_unassigned(bitmask: int)` — past tense ✓
- `assignment_confirmed(tile_set: TileSetResource)` — past tense ✓
- `assignment_cancelled` — past tense ✓
- `map_saved(path: String)` — past tense ✓
- `map_loaded(path: String)` — past tense ✓
- `load_failed(path: String, error: String)` — past tense ✓
- `map_migrated(path: String, from_version: int)` — past tense ✓
- `tile_painted(cell: Vector3i)` — past tense ✓
- `tile_erased(cell: Vector3i)` — past tense ✓
