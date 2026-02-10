# Quickstart: Editor Tile Refinements

**Feature**: 003-editor-tile-refinements
**Date**: 2026-02-10

## Prerequisites

- Godot 4.6 installed
- Project opened in Godot editor
- `.res` ArrayMesh files available in `assets/tile_sets/TileSet_0_Basic/`

## Quick Test

1. Open `scenes/map_editor/map_editor.tscn` in the Godot editor.
2. Press F5 to run.
3. **Paint offset test**: Left-click on the grid — tiles should appear directly under the cursor, not shifted upward.
4. **16m tile size test**: Each painted tile should be visually large (16m per cell). The camera should provide a comfortable overview.
5. **Import .res test**: Click "Import Tile Set" → select the `assets/tile_sets/TileSet_0_Basic/` folder → verify all 16 meshes appear in the assignment dialog → assign meshes to slots → confirm → paint with the new tile set.

## Files Changed

| File | Change |
|------|--------|
| `scenes/map_editor/map_editor.tscn` | cell_size → 16m, cell_center_y → false, camera position → (512, 0, 512) |
| `scenes/map_editor/map_editor.gd` | Import dialog: file picker → folder picker |
| `scripts/map_editor/tile_set_importer.gd` | Rewrite: .glb → .res folder loading |
| `scripts/map_editor/tile_set_manager.gd` | import_tile_set() takes folder path; basic cube 16m |
| `scripts/map_editor/tile_set_resource.gd` | source_glb → source_folder |
| `scripts/map_editor/mesh_library_builder.gd` | Error placeholder scaled to 12.8m |
| `scripts/map_editor/editor_camera.gd` | Pan/zoom scaled ×16 |

## Verification Checklist

- [ ] Paint offset: Tiles align with cursor (no vertical shift)
- [ ] 16m cells: Each tile fills a 16×16×16 cell
- [ ] Placeholder cube: Fills full 16m cell, no gaps
- [ ] Error placeholder: Visible magenta box (12.8m) when mesh missing
- [ ] .res import: 16 meshes load from TileSet_0_Basic folder
- [ ] Assignment dialog: All 15 slots assignable from imported meshes
- [ ] Auto-tiling: Neighbor-aware variants work after import
- [ ] Save/Load: Maps save and load correctly at 16m scale
- [ ] Camera: Comfortable navigation with WASD + scroll wheel
