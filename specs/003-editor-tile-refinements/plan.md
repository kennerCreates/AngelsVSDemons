# Implementation Plan: Editor Tile Refinements

**Branch**: `003-editor-tile-refinements` | **Date**: 2026-02-10 | **Spec**: [spec.md](spec.md)
**Input**: Feature specification from `/specs/003-editor-tile-refinements/spec.md`

## Summary

Three targeted refinements to the map editor: (1) fix the vertical offset between cursor and painted tile by disabling GridMap Y-axis cell centering, (2) rewrite the tile set importer to load .res ArrayMesh files from a folder instead of .glb files, and (3) scale the grid from 1m to 16m cells with proportional camera/placeholder adjustments.

## Technical Context

**Language/Version**: GDScript (statically typed) — Godot 4.6
**Primary Dependencies**: GridMap, MeshLibrary, Camera3D, ResourceLoader (all built-in Godot)
**Storage**: JSON files for map persistence (V2 format, unchanged) and .res binary resource files for meshes
**Testing**: Manual visual testing in Godot editor (F5 run)
**Target Platform**: Desktop (Windows/Linux) — Godot editor tool
**Project Type**: Single Godot project
**Performance Goals**: Real-time editor response (60 FPS during paint/erase)
**Constraints**: Editor-only tool; no runtime gameplay performance implications
**Scale/Scope**: 64×64 grid, 15+ mesh variants per tile set, single user

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Status | Notes |
|-----------|--------|-------|
| I. Frame Budget Sovereignty | N/A | Editor tool — no unit count dimension |
| II. Manager-Centric Architecture | N/A | Editor tool — standard Godot nodes appropriate |
| III. Batch Rendering Discipline | N/A | Editor tool — no massed unit rendering |
| IV. Temporal Load Distribution | N/A | Editor tool — no AI/pathfinding loads |
| V. GDScript Performance Discipline | PASS | Static typing mandatory in all files; no hot-loop changes |
| VI. Flow-Field Navigation | N/A | Editor tool — no navigation |
| VII. Object Pooling & Memory Contiguity | N/A | Editor tool — UI lifecycle uses queue_free (acceptable in editor) |
| VIII. Level-of-Detail Scaling | N/A | Editor tool — no LOD concerns |
| IX. Observability & Stress Testing | N/A | Editor tool — no stress test dimension |
| X. Code Reuse Mandate | PASS | Reusing existing TileSetResource, MeshLibraryBuilder, AutoTiler patterns |
| XI. Signal Conventions | PASS | All signals remain past tense (no new signals needed) |
| XII. Fail-Loud Development & Testability | PASS | Existing assert + push_error pattern maintained |

**Performance Validation Gates**: N/A — editor tooling has no unit-count dimension. All six gates (Complexity Audit, Frame Budget Proof, Stress Test, Performance Forecast, Memory Audit, Rendering Audit) do not apply.

**GATE RESULT: PASS** — No violations. Proceeding to Phase 0.

## Project Structure

### Documentation (this feature)

```text
specs/003-editor-tile-refinements/
├── plan.md              # This file
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/           # Phase 1 output
│   └── editor-api.md    # Updated API contracts
└── tasks.md             # Phase 2 output (/speckit.tasks)
```

### Source Code (repository root)

```text
scenes/
  map_editor/
    map_editor.tscn          # GridMap cell_size + cell_center_y change
    map_editor.gd            # Import dialog: file → folder picker
    tile_assignment_dialog.gd # No changes needed

scripts/
  map_editor/
    tile_painter.gd          # No changes needed (ground plane stays at Y=0)
    tile_set_importer.gd     # REWRITE: .glb → .res folder loading
    tile_set_manager.gd      # Update import_tile_set() + load_tile_set_definitions() + basic cube size
    tile_set_resource.gd     # source_glb → source_folder field; JSON format update
    mesh_library_builder.gd  # Scale error placeholder to 16m
    auto_tiler.gd            # No changes needed
    map_serializer.gd        # No changes needed (grid indices, not world coords)
    editor_camera.gd         # Scale pan/zoom/position for 16m cells

assets/
  tile_sets/
    TileSet_0_Basic/         # Existing .res ArrayMesh files (input)
```

**Structure Decision**: Existing single-project Godot structure. All changes are in-place modifications to existing files — no new files created.

## Complexity Tracking

> No Constitution violations requiring justification.

## Change Analysis

### Change 1: Paint Offset Fix

**Root Cause**: The GridMap .tscn sets `cell_center_x = false` and `cell_center_z = false`, but `cell_center_y` is not set (defaults to `true`). With Y-centering enabled, the mesh at grid cell (x, 0, z) is visually centered at world Y=0 — half above, half below. From the angled camera, this makes tiles appear shifted upward from where the cursor hits the Y=0 ground plane.

**Fix**: Add `cell_center_y = false` to the GridMap node in `map_editor.tscn`. This makes cell (x, 0, z) sit with its bottom at Y=0, flush with the ground plane intersection. No code changes needed — the ground plane at Y=0 in `tile_painter.gd` and the `local_to_map()` conversion both remain correct.

**Files**: `map_editor.tscn` (1 line addition)

### Change 2: .res ArrayMesh Import

**Current flow**: User selects a single .glb file → `GLTFDocument` extracts meshes → assignment dialog.

**New flow**: User selects a folder of .res files → `ResourceLoader.load()` loads each .res → filter for ArrayMesh type → assignment dialog.

**Files**:
- `tile_set_importer.gd` — Rewrite: replace `load_glb()` with `load_res_folder()`; remove `_collect_meshes()` and `copy_glb_to_assets()` (no copy needed — .res files already live in assets/tile_sets/)
- `tile_set_resource.gd` — Rename `source_glb: String` → `source_folder: String`; update `save_to_file()` / `load_from_file()` JSON key
- `tile_set_manager.gd` — Update `import_tile_set()` signature from `glb_path` to `folder_path`; update `load_tile_set_definitions()` to load .res from subfolder
- `map_editor.gd` — Change `_import_dialog` to `FILE_MODE_OPEN_DIR`; update title/filter; change signal from `file_selected` to `dir_selected`; update `_on_import_file_selected` → `_on_import_folder_selected`

### Change 3: 16m Tile Size

**Files**:
- `map_editor.tscn` — `cell_size = Vector3(16, 16, 16)`; CameraPivot position `(512, 0, 512)` to center on 64-cell grid
- `tile_set_manager.gd` — `_register_basic_cube()`: cube size `Vector3(16, 16, 16)`
- `mesh_library_builder.gd` — `create_error_placeholder()`: box size `Vector3(12.8, 12.8, 12.8)` (80% of 16m)
- `editor_camera.gd` — Scale proportionally: `pan_speed = 320.0`, `zoom_min = 80.0`, `zoom_max = 640.0`; camera start zoom at midpoint `(80 + 640) / 2 = 360`
