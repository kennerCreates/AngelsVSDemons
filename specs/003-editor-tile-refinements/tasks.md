# Tasks: Editor Tile Refinements

**Input**: Design documents from `/specs/003-editor-tile-refinements/`
**Prerequisites**: plan.md (required), spec.md (required), research.md, data-model.md, contracts/editor-api.md

**Tests**: Not requested — manual visual testing per quickstart.md.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

---

## Phase 1: Setup

**Purpose**: No project setup needed — all changes are modifications to existing files in an established Godot project.

*(No tasks in this phase)*

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Rename the `source_glb` field to `source_folder` on TileSetResource — this blocks the .res import pipeline (US2) and must complete before US2 implementation tasks.

- [x] T001 Rename `source_glb` field to `source_folder` in `scripts/map_editor/tile_set_resource.gd` — update the field declaration, `save_to_file()` JSON key from `"source_glb"` to `"source_folder"`, and `load_from_file()` validation/parsing to read `"source_folder"` instead of `"source_glb"`

**Checkpoint**: TileSetResource data class ready for .res folder-based pipeline

---

## Phase 3: User Story 1 — Accurate Paint Cursor Alignment (Priority: P1) 🎯 MVP

**Goal**: Fix the vertical offset between cursor and painted tile so tiles appear directly under the mouse cursor.

**Independent Test**: Open the editor (F5), paint tiles — they should appear directly under the cursor with no upward shift.

### Implementation for User Story 1

- [x] T002 [US1] Add `cell_center_y = false` to the GridMap node in `scenes/map_editor/map_editor.tscn` — add the property after the existing `cell_center_z = false` line. This aligns the cell bottom with Y=0 so painted tiles sit flush on the ground plane where the cursor intersects. See research.md R-001.

**Checkpoint**: Paint offset fixed. Tiles align with cursor. US1 is independently verifiable by painting tiles and confirming no vertical shift.

---

## Phase 4: User Story 2 — Import .res ArrayMesh Files (Priority: P2)

**Goal**: Replace the .glb import pipeline with folder-based .res ArrayMesh loading so Blender-exported meshes can be imported directly.

**Independent Test**: Click "Import Tile Set" → select `assets/tile_sets/TileSet_0_Basic/` folder → verify all 16 meshes appear in the assignment dialog → assign and paint.

### Implementation for User Story 2

- [x] T003 [P] [US2] Rewrite `scripts/map_editor/tile_set_importer.gd` — replace `load_glb()` with `load_res_folder(folder_path: String) -> Array[Dictionary]` that scans a folder with `DirAccess`, loads each `.res` file via `ResourceLoader.load()`, checks `is ArrayMesh`, and returns `{"name": file_basename, "mesh": mesh}` entries. Remove `_collect_meshes()` and `copy_glb_to_assets()`. Keep `validate_mesh_size()` and `get_size_warnings()` unchanged. See contracts/editor-api.md TileSetImporter.

- [x] T004 [P] [US2] Update `scenes/map_editor/map_editor.gd` import dialog — change `_import_dialog` from `FILE_MODE_OPEN_FILE` to `FILE_MODE_OPEN_DIR`; remove the `.glb` filter; update `title` to `"Import Tile Set (folder of .res files)"`; change signal from `file_selected` to `dir_selected`; rename handler from `_on_import_file_selected` to `_on_import_folder_selected`; set `current_dir` to `ProjectSettings.globalize_path("res://assets/tile_sets/")`. Update `_on_import_folder_selected` to derive `default_name` from the folder name (last path component) instead of `.glb` basename.

- [x] T005 [US2] Update `scripts/map_editor/tile_set_manager.gd` import and load methods — (a) change `import_tile_set(glb_path: String)` signature to `import_tile_set(folder_path: String)`, call `TileSetImporter.load_res_folder()` instead of `load_glb()`, derive `default_name` from folder name, set `ts.source_folder` instead of `ts.source_glb`, remove `copy_glb_to_assets()` call; (b) update `load_tile_set_definitions()` to read `ts.source_folder` and call `TileSetImporter.load_res_folder(dir_path.path_join(ts.source_folder))` instead of loading a .glb file. Also update `_register_basic_cube()` to set `ts.source_folder = ""` instead of `ts.source_glb = ""`.

**Checkpoint**: .res import pipeline complete. Can import folder of .res files, assign meshes, and paint with auto-tiling. US2 independently verifiable.

---

## Phase 5: User Story 3 — 16-Meter Tile Size (Priority: P2)

**Goal**: Scale the grid from 1m to 16m cells so Blender-authored meshes fit correctly without scaling.

**Independent Test**: Open the editor, paint tiles — each tile should be visually large (16m), placeholder cube fills the cell, camera provides comfortable navigation.

### Implementation for User Story 3

- [x] T006 [P] [US3] Update GridMap and CameraPivot in `scenes/map_editor/map_editor.tscn` — change `cell_size = Vector3(16, 16, 16)` on the GridMap node; update CameraPivot transform position from `(32, 0, 32)` to `(512, 0, 512)` to center on the 64-cell grid at 16m scale. See research.md R-005.

- [x] T007 [P] [US3] Scale editor camera in `scripts/map_editor/editor_camera.gd` — update `@export var pan_speed` from `20.0` to `320.0`, `zoom_min` from `5.0` to `80.0`, `zoom_max` from `40.0` to `640.0`. The camera start zoom (set in `_ready()`) will auto-adjust since it uses `(zoom_min + zoom_max) / 2.0`.

- [x] T008 [US3] Update placeholder cube to 16m in `scripts/map_editor/tile_set_manager.gd` — in `_register_basic_cube()`, change `cube.size = Vector3(1.0, 1.0, 1.0)` to `cube.size = Vector3(16.0, 16.0, 16.0)`.

- [x] T009 [P] [US3] Scale error placeholder in `scripts/map_editor/mesh_library_builder.gd` — in `create_error_placeholder()`, change `box.size = Vector3(0.8, 0.8, 0.8)` to `box.size = Vector3(12.8, 12.8, 12.8)` (80% of 16m cell, same ratio as before).

**Checkpoint**: 16m tile size active. Placeholder fills cell, camera comfortable. US3 independently verifiable.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Validate all three changes work together end-to-end.

- [ ] T010 Run quickstart.md verification checklist — open editor (F5), verify: (1) paint offset fixed, (2) tiles are 16m, (3) placeholder cube fills cell, (4) import .res folder works with TileSet_0_Basic, (5) assignment dialog functional, (6) auto-tiling works after import, (7) save/load preserves cell positions, (8) camera navigation comfortable.

---

## Dependencies & Execution Order

### Phase Dependencies

- **Foundational (Phase 2)**: No dependencies — can start immediately. BLOCKS Phase 4 (US2).
- **US1 (Phase 3)**: No dependencies — can start immediately (in parallel with Phase 2).
- **US2 (Phase 4)**: Depends on Phase 2 (TileSetResource field rename).
- **US3 (Phase 5)**: No dependencies on other phases — can start immediately (in parallel with Phase 2, 3, 4).
- **Polish (Phase 6)**: Depends on all user stories being complete.

### User Story Dependencies

- **User Story 1 (P1)**: Fully independent — single .tscn property change.
- **User Story 2 (P2)**: Depends on T001 (TileSetResource field rename). Independent of US1 and US3.
- **User Story 3 (P2)**: Fully independent — touches different properties/functions than US1 and US2.

### Shared File Coordination

| File | US1 | US2 | US3 | Conflict? |
|------|-----|-----|-----|-----------|
| `map_editor.tscn` | T002 (cell_center_y) | — | T006 (cell_size, camera pivot) | No — different properties |
| `tile_set_manager.gd` | — | T005 (import/load + source_folder in _register_basic_cube) | T008 (cube size in _register_basic_cube) | Same function, different lines — run T008 after T005 |

### Parallel Opportunities

- T002 (US1), T003 (US2), T004 (US2), T006 (US3), T007 (US3), T009 (US3) can all be worked on in parallel once T001 completes (T003–T005 need T001; others have no dependency).
- Within US3: T006, T007, T009 are [P] — different files. T008 shares `_register_basic_cube()` with T005 (US2) so must run after T005.
- Within US2: T003 and T004 are [P] — different files. T005 depends on T003 (needs load_res_folder to exist).

---

## Parallel Example: US2 + US3 Concurrent

```text
# After T001 completes, launch these in parallel:

# US2 pair (different files):
Task: T003 "Rewrite tile_set_importer.gd with load_res_folder()"
Task: T004 "Update map_editor.gd import dialog to folder picker"

# US3 trio (different files):
Task: T006 "Update map_editor.tscn cell_size and camera pivot"
Task: T007 "Scale editor_camera.gd pan/zoom"
Task: T009 "Scale mesh_library_builder.gd error placeholder"

# Then sequentially:
Task: T005 "Update tile_set_manager.gd import/load methods" (after T003)
Task: T008 "Update tile_set_manager.gd basic cube to 16m" (after T005 — same function)
Task: T010 "Run quickstart.md validation" (after all)
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete T001 (Foundational)
2. Complete T002 (US1 — paint offset fix)
3. **STOP and VALIDATE**: Paint tiles — no vertical shift
4. This alone makes the editor usable for precise painting

### Incremental Delivery

1. T001 → Foundational ready
2. T002 → US1 complete (paint offset fixed) → Verify
3. T003 + T004 + T005 → US2 complete (.res import works) → Verify
4. T006 + T007 + T008 + T009 → US3 complete (16m tiles) → Verify
5. T010 → Full end-to-end validation

### Recommended Execution Order (Single Developer)

T001 → T002 → T003 → T004 → T005 → T006 → T007 → T008 → T009 → T010

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- No new files created — all tasks modify existing files
- Manual visual testing (F5 run) after each checkpoint
- The .tscn file is shared between US1 and US3 but touches different properties — no conflict
- The tile_set_manager.gd file is shared between US2 and US3 but touches different functions — no conflict
