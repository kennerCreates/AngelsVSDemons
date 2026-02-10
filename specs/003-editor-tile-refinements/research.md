# Research: Editor Tile Refinements

**Feature**: 003-editor-tile-refinements
**Date**: 2026-02-10

## R-001: GridMap cell_center_y and Paint Offset

**Decision**: Set `cell_center_y = false` on the GridMap node to fix the vertical offset between cursor and painted tile.

**Rationale**: The existing scene sets `cell_center_x = false` and `cell_center_z = false` but omits `cell_center_y`, which defaults to `true` in Godot 4.6. With Y-centering enabled, a cell at grid index (x, 0, z) has its mesh centered at world Y=0 (half above, half below the ground plane). The `TilePainter` raycasts against `Plane(Vector3.UP, 0.0)` — the intersection is at Y=0, which maps to the correct grid cell, but the visual mesh extends above the cursor hit point. From the angled camera (~75° pitch), this makes tiles appear shifted upward on screen.

Setting `cell_center_y = false` aligns the cell's bottom with Y=0. The mesh sits on top of the ground plane, matching the cursor intersection. No changes needed to `TilePainter._ground_plane` or `GridMap.local_to_map()` — both work correctly with the cell origin at the bottom.

**Alternatives considered**:
- Offset the ground plane upward by half the cell height — rejected because it couples the plane position to cell size and would need updating whenever cell size changes.
- Shift the camera or raycast logic — rejected as it adds complexity without addressing the root cause.

## R-002: Loading .res ArrayMesh Files via ResourceLoader

**Decision**: Use `ResourceLoader.load(path)` to load each `.res` file, then check if the returned resource is an `ArrayMesh`.

**Rationale**: Godot's `ResourceLoader.load()` natively handles `.res` binary resource files. Since the Blender export pipeline already produces individual `.res` ArrayMesh files (one per mesh variant), each file can be loaded directly — no scene graph traversal or GLTF parsing needed. The file name (without `.res` extension) serves as the mesh name, matching the convention used by the existing `.glb` pipeline (which used `MeshInstance3D.name`).

The `.res` files already reside in `assets/tile_sets/<FolderName>/`, so no file-copy step is needed (unlike `copy_glb_to_assets()`). The tile set name is derived from the folder name.

**Alternatives considered**:
- Keep .glb import alongside .res — rejected because the user explicitly requested replacing .glb with .res, and maintaining both pipelines adds unnecessary complexity.
- Load a single combined .tres/.res file — rejected because the Blender pipeline exports individual per-mesh .res files.

## R-003: Folder-Based Import UI (FileDialog.FILE_MODE_OPEN_DIR)

**Decision**: Change the import dialog from `FILE_MODE_OPEN_FILE` (selecting a single .glb) to `FILE_MODE_OPEN_DIR` (selecting a folder containing .res files).

**Rationale**: Since .res files are individual files in a folder, the user needs to select the containing folder rather than a single file. Godot's `FileDialog` supports `FILE_MODE_OPEN_DIR` natively. The signal changes from `file_selected` to `dir_selected` — both emit a `String` path. The default `current_dir` should point to `res://assets/tile_sets/` so users can quickly navigate to their tile set folders.

**Alternatives considered**:
- Select any single .res file and infer the parent folder — rejected because it's confusing UX (user selects one file but all siblings get loaded).
- Auto-scan subfolders on startup instead of manual import — rejected because the existing workflow uses an explicit import button, and the startup scan already handles previously-imported sets via `load_tile_set_definitions()`.

## R-004: TileSetResource Persistence Field Change (source_glb → source_folder)

**Decision**: Rename the `source_glb: String` field on `TileSetResource` to `source_folder: String` and update the JSON serialization key from `"source_glb"` to `"source_folder"`.

**Rationale**: The field previously held the .glb filename (e.g., `"terrainset_1.glb"`). With .res import, it should hold the subfolder name (e.g., `"TileSet_0_Basic"`). The `load_tile_set_definitions()` function uses this to locate meshes on startup — it now looks for a subfolder instead of a .glb file.

**Backward compatibility**: Existing JSON files with `"source_glb"` will fail to load correctly since the key changes. However, the only existing tile set definitions were created during development of 002-auto-tiling using .glb files that are being replaced. A clean break is acceptable — no migration needed.

**Alternatives considered**:
- Keep `source_glb` field name but store a folder path — rejected because the name would be misleading.
- Add backward-compat reading of both keys — rejected as premature; no deployed saves depend on the old format.

## R-005: 16m Cell Size Proportional Scaling

**Decision**: Scale all size-dependent values by a factor of 16× from the current 1m baseline.

**Rationale**: The Blender-authored meshes are modeled at 16m scale. The GridMap `cell_size` must match so meshes fill cells without runtime scaling. All proportional values need updating:

| Value | Old (1m) | New (16m) | Location |
|-------|----------|-----------|----------|
| GridMap cell_size | `(1, 1, 1)` | `(16, 16, 16)` | `map_editor.tscn` |
| Basic cube mesh size | `(1, 1, 1)` | `(16, 16, 16)` | `tile_set_manager.gd` |
| Error placeholder size | `(0.8, 0.8, 0.8)` | `(12.8, 12.8, 12.8)` | `mesh_library_builder.gd` |
| Camera pan speed | `20.0` | `320.0` | `editor_camera.gd` |
| Camera zoom min | `5.0` | `80.0` | `editor_camera.gd` |
| Camera zoom max | `40.0` | `640.0` | `editor_camera.gd` |
| CameraPivot position | `(32, 0, 32)` | `(512, 0, 512)` | `map_editor.tscn` |

The 64-cell MAP_SIZE remains unchanged — it's a grid index count, not a world distance.

**Alternatives considered**:
- Keep 1m cells and apply a 16× scale transform to imported meshes — rejected because it introduces a fragile transform layer and violates the "meshes should match cell size" convention.
- Change MAP_SIZE — not needed; 64 cells × 16m = 1024m is a reasonable map dimension.
