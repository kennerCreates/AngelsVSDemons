# Tasks: Map Editor — Tile Drawing

**Input**: Design documents from `/specs/001-map-editor/`
**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/editor-api.md, quickstart.md

**Tests**: Not requested — manual in-editor testing only (per plan.md).

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

## Path Conventions

- **Scene files**: `scenes/map_editor/`
- **Reusable scripts**: `scripts/map_editor/`
- **Saved maps**: `maps/`

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Create the Godot project directories and ensure the project is runnable

- [x] T001 Create project directory structure: `scenes/map_editor/`, `scripts/map_editor/`, `maps/`

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Build the reusable scripts and scene tree that ALL user stories depend on

**CRITICAL**: No user story work can begin until this phase is complete

- [x] T002 [P] Implement `MeshLibraryBuilder` with a `build_library() -> MeshLibrary` static function that creates a MeshLibrary with a single BoxMesh item (ID 0 = land, cell_size 1×1×1, corner-aligned) in `scripts/map_editor/mesh_library_builder.gd` — see research.md R-004
- [x] T003 [P] Implement `EditorCamera` with `pan(direction: Vector2, delta: float)` and `zoom(amount: float)` methods, exported properties (`pan_speed=20.0`, `zoom_speed=2.0`, `zoom_min=5.0`, `zoom_max=40.0`, `camera_pitch_deg=-35.0`), WASD/arrow key panning in `_process()`, and mouse wheel zoom in `_unhandled_input()` — attach to CameraPivot node — in `scripts/map_editor/editor_camera.gd` — see research.md R-005 and contracts/editor-api.md
- [x] T004 Build the scene tree in `scenes/map_editor/map_editor.tscn`: MapEditor (Node3D) root → GridMap child → CameraPivot (Node3D) → CameraArm (Node3D, pitched ~35°) → Camera3D (perspective) → WorldEnvironment + DirectionalLight3D → UI (CanvasLayer) → MarginContainer → HBoxContainer → SaveButton + LoadButton — see quickstart.md scene tree
- [x] T005 Create base orchestration script `scenes/map_editor/map_editor.gd`: in `_ready()` build MeshLibrary via `MeshLibraryBuilder.build_library()`, assign it to GridMap, store references to GridMap, CameraPivot, and Camera3D nodes — see contracts/editor-api.md MapEditorMain interface

**Checkpoint**: Scene opens in Godot, shows empty GridMap with navigable camera (WASD pan, wheel zoom), Save/Load buttons visible in UI

---

## Phase 3: User Story 1 — Paint Land Tiles (Priority: P1) MVP

**Goal**: Designer can left-click or left-click-drag on the grid to place land tiles with immediate visual feedback

**Independent Test**: Open the editor, left-click on empty cells, verify land tiles (BoxMesh blocks) appear at clicked positions. Click-and-drag across multiple cells and verify all cells fill. Click on an already-filled cell and verify no error or duplicate.

### Implementation for User Story 1

- [x] T006 [US1] Implement `TilePainter` in `scripts/map_editor/tile_painter.gd`: `screen_to_grid_cell(screen_pos: Vector2) -> Vector3i` using Plane(Vector3.UP, 0) intersection with `Camera3D.project_ray_origin/normal`, then `GridMap.local_to_map()`; `paint_at(cell: Vector3i) -> void` which MUST call `is_within_bounds()` internally and return early if out of bounds, otherwise call `GridMap.set_cell_item(cell, 0)` if cell is empty; `is_within_bounds(cell: Vector3i) -> bool` checking against map size (64×64 default); `tile_painted` signal emitted on successful paint — see research.md R-001, R-002 and contracts/editor-api.md TilePainter interface
- [x] T007 [US1] Add paint input routing in `scenes/map_editor/map_editor.gd`: handle `_unhandled_input(event)` for `InputEventMouseButton` (left-click press/release to set `_painting` bool) and `InputEventMouseMotion` (continuous paint while `_painting`); use `_last_painted_cell: Vector3i` guard to deduplicate redundant `paint_at()` calls during drag — see research.md R-002

**Checkpoint**: User Story 1 fully functional — left-click and drag to paint land tiles on the grid

---

## Phase 4: User Story 2 — Erase Tiles (Priority: P2)

**Goal**: Designer can right-click or right-click-drag to remove land tiles, returning cells to empty space

**Independent Test**: Paint some tiles (US1), right-click on filled cells, verify they disappear. Right-click-drag across multiple tiles and verify all are removed. Right-click on empty cells and verify no error.

### Implementation for User Story 2

- [x] T008 [US2] Add `erase_at(cell: Vector3i) -> void` method to `scripts/map_editor/tile_painter.gd`: MUST call `is_within_bounds()` internally and return early if out of bounds, otherwise call `GridMap.set_cell_item(cell, GridMap.INVALID_CELL_ITEM)` if cell is occupied; emit `tile_erased` signal on successful erase — see contracts/editor-api.md TilePainter interface and data-model.md state transitions
- [x] T009 [US2] Add erase input routing in `scenes/map_editor/map_editor.gd`: handle right-click press/release to set `_erasing` bool, continuous erase on `InputEventMouseMotion` while `_erasing`, `_last_erased_cell: Vector3i` dedup guard — mirror the paint input pattern from T007

**Checkpoint**: User Stories 1 AND 2 both work — left-click paints, right-click erases, no mode switch needed

---

## Phase 5: User Story 3 — Save and Load Maps (Priority: P3)

**Goal**: Designer can save the current map to a JSON file and load a previously saved map, with error handling for invalid files

**Independent Test**: Paint a map, click Save, choose a file path in `maps/`, close and reopen, click Load, select the file, verify the map matches exactly. Load a corrupted file and verify error message appears without losing the current map.

### Implementation for User Story 3

- [x] T010 [P] [US3] Implement `MapSerializer` in `scripts/map_editor/map_serializer.gd`: `save_map(grid_map: GridMap, path: String) -> Error` iterating `grid_map.get_used_cells()` to build JSON per data-model.md format (version=1, cell_size, cells array with x/y/z/item/orientation); `load_map(grid_map: GridMap, path: String) -> Error` reading JSON, calling `validate_map_file()`, `grid_map.clear()`, then `set_cell_item()` per cell; `validate_map_file(path: String) -> bool` checking version, cell_size positivity, cell coordinate types, duplicate position rejection; signals `map_saved`, `map_loaded`, `load_failed` — see research.md R-003, data-model.md, and contracts/editor-api.md MapSerializer interface
- [x] T011 [US3] Wire Save/Load buttons in `scenes/map_editor/map_editor.gd`: connect SaveButton.pressed to open a `FileDialog` (save mode, filter `*.json`, default dir `maps/`), on file selected call `MapSerializer.save_map()`; connect LoadButton.pressed to open `FileDialog` (load mode), on file selected call `MapSerializer.load_map()`; connect `load_failed` signal to display error (push_error + optional Label) while keeping current map intact — see spec.md acceptance scenarios and FR-011

**Checkpoint**: All three user stories independently functional — paint, erase, save, and load maps

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Edge cases, validation hardening, and end-to-end verification

- [x] T012 [P] Verify boundary enforcement in `scripts/map_editor/tile_painter.gd`: confirm `paint_at()` and `erase_at()` internally guard via `is_within_bounds()` (implemented in T006/T008), test by attempting paint/erase at coordinates outside 64×64 bounds and verifying silent no-op per spec.md edge cases and FR-012
- [x] T013 Run quickstart.md end-to-end validation: open `scenes/map_editor/map_editor.tscn` and verify: (1) paint via left-click and drag, (2) erase via right-click and drag, (3) camera WASD pan + wheel zoom, (4) save button → file dialog → maps/*.json, (5) load button → file dialog → verify 100% fidelity (SC-003), (6) corrupted file → error message + current map intact, (7) save empty map without error (EC-003), (8) drag-paint 100+ tiles fluidly (SC-001), (9) all tile ops reflect same-frame with no perceptible delay (SC-002), (10) verify 60 FPS responsiveness (SC-004)

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies — can start immediately
- **Foundational (Phase 2)**: Depends on Setup (T001) — BLOCKS all user stories
- **User Story 1 (Phase 3)**: Depends on Foundational (Phase 2) completion
- **User Story 2 (Phase 4)**: Depends on User Story 1 (Phase 3) — extends tile_painter.gd and map_editor.gd
- **User Story 3 (Phase 5)**: Depends on Foundational (Phase 2) — map_serializer.gd is independent, but button wiring extends map_editor.gd from Phase 4
- **Polish (Phase 6)**: Depends on all user stories being complete

### User Story Dependencies

- **User Story 1 (P1)**: Can start after Foundational (Phase 2) — no dependencies on other stories
- **User Story 2 (P2)**: Depends on US1 — extends the same files (tile_painter.gd, map_editor.gd) and needs tiles to exist for erase testing
- **User Story 3 (P3)**: map_serializer.gd (T010) can start after Foundational; button wiring (T011) should follow US2 to avoid merge conflicts in map_editor.gd

### Within Each User Story

- Script logic before input routing (script must exist before orchestrator can call it)
- Each story extends existing files incrementally
- Story complete before moving to next priority

### Parallel Opportunities

- **Phase 2**: T002 (mesh_library_builder.gd) and T003 (editor_camera.gd) can run in parallel — different files, no dependencies
- **Phase 5**: T010 (map_serializer.gd) can start as early as Phase 2 completion — standalone file with no US1/US2 dependencies
- **Cross-phase**: While US1/US2 are being implemented, T010 (map_serializer.gd) can be developed in parallel since it's a separate file

---

## Parallel Example: Foundational Phase

```text
# These two scripts can be written simultaneously (different files, no deps):
Task T002: "Implement MeshLibraryBuilder in scripts/map_editor/mesh_library_builder.gd"
Task T003: "Implement EditorCamera in scripts/map_editor/editor_camera.gd"
```

## Parallel Example: Cross-Phase

```text
# While US1 paint input is being wired (T007), MapSerializer can start:
Task T007: "Add paint input routing in scenes/map_editor/map_editor.gd"     [US1]
Task T010: "Implement MapSerializer in scripts/map_editor/map_serializer.gd" [US3, separate file]
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup (T001)
2. Complete Phase 2: Foundational (T002–T005)
3. Complete Phase 3: User Story 1 — Paint Land Tiles (T006–T007)
4. **STOP and VALIDATE**: Open editor, left-click to paint tiles, verify visual feedback
5. Demo-ready: A working tile painter with camera navigation

### Incremental Delivery

1. Setup + Foundational → Scene opens with navigable camera
2. Add User Story 1 → Paint tiles on click/drag → **MVP!**
3. Add User Story 2 → Erase tiles on right-click/drag → Full editing loop
4. Add User Story 3 → Save/load maps to JSON → Persistent editing
5. Polish → Edge cases, validation, end-to-end verification

---

## Notes

- All GDScript files must use static typing per constitution Principle V
- All signals must use past tense per constitution Principle XI (tile_painted, tile_erased, map_saved, map_loaded, load_failed)
- Use `push_error()` on validation failures per constitution Principle XII (Fail-Loud Development)
- GridMap operations must stay on main thread per godotengine/godot#63106
- Target: 60 FPS with maps up to 256×256 cells (65,536 tiles) per plan.md performance goals
