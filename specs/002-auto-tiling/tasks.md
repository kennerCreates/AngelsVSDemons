# Tasks: Auto-Tiling for Grid Map

**Input**: Design documents from `/specs/002-auto-tiling/`
**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/editor-api.md, quickstart.md

**Tests**: Not requested — manual in-editor testing only (per plan.md). Runtime validation via `assert` + `push_error` is built into implementation tasks.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Create directory structure for imported tile set assets

- [X] T001 Create `assets/tile_sets/` directory for imported .glb files and tile set definition JSON files

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core data classes and pure utilities that ALL user stories depend on. These have no scene dependencies and can be implemented and validated in isolation.

**CRITICAL**: No user story work can begin until this phase is complete

- [X] T002 [P] Implement TileSetResource data class in `scripts/map_editor/tile_set_resource.gd` — extends RefCounted with properties: `tile_set_name: String`, `source_glb: String`, `assignments: Dictionary` (int→String mapping canonical bitmask→mesh name), `meshes: Dictionary` (String→Mesh), `item_id_offset: int`, `lookup_table: Dictionary` (int→Array). Methods: `save_to_file(dir_path: String) -> Error` serializing to JSON per data-model.md tile set definition format, `load_from_file(file_path: String) -> Error`, `get_missing_bitmasks() -> Array[int]` returning all 47 canonical bitmasks without assignments, `assign_mesh(bitmask: int, mesh_name: String)`, `unassign_mesh(bitmask: int)`. Signals: `variant_assigned(bitmask: int, mesh_name: String)`, `variant_unassigned(bitmask: int)`
- [X] T003 [P] Implement AutoTiler utility in `scripts/map_editor/auto_tiler.gd` — pure data utility (no scene dependencies). Constants: `BIT_NW=1`, `BIT_N=2`, `BIT_NE=4`, `BIT_W=8`, `BIT_E=16`, `BIT_SW=32`, `BIT_S=64`, `BIT_SE=128`, `Y_ROT_0=0`, `Y_ROT_90=1`, `Y_ROT_180=2`, `Y_ROT_270=3`, `ERROR_ITEM_ID=0`, `NEIGHBOR_OFFSETS` (8 Vector3i directions). Methods: `compute_bitmask(cell: Vector3i, cell_sets: Dictionary, tile_set_name: String) -> int` using blob rule (diagonals only when both adjacent cardinals present per research.md R-003), `get_variant(bitmask: int, lookup_table: Dictionary) -> Array` returning `[item_id, orientation]` or `[ERROR_ITEM_ID, 0]` for missing entries, `build_lookup_table(tile_set: TileSetResource) -> Dictionary` generating all 47 bitmask→[item_id, orientation] entries with Y-rotation equivalences for the 15 unique shapes (per research.md R-003 table), `get_affected_neighbors(cell: Vector3i) -> Array[Vector3i]` returning up to 8 neighbor positions
- [X] T004 [P] Extend MeshLibraryBuilder in `scripts/map_editor/mesh_library_builder.gd` — add `create_error_placeholder() -> Mesh` returning a magenta 0.8-scale unlit BoxMesh (per research.md R-005), add `build_library(tile_sets: Array[TileSetResource]) -> MeshLibrary` that creates error placeholder at item ID 0 then calls `add_tile_set_meshes()` for each tile set, add `add_tile_set_meshes(library: MeshLibrary, tile_set: TileSetResource)` inserting meshes at the tile set's `item_id_offset`. Preserve existing functionality for backward compatibility

**Checkpoint**: Foundation ready — TileSetResource, AutoTiler, and MeshLibraryBuilder are implemented and user story work can begin

---

## Phase 3: User Story 1 — Auto-Tile Placement with Neighbor-Aware Variants (Priority: P1) MVP

**Goal**: Designer paints/erases tiles and the editor automatically selects the correct visual variant (from up to 47 neighbor configurations) with correct rotation. The built-in "basic_cube" tile set makes this immediately usable without importing custom meshes.

**Independent Test**: Paint a cluster of tiles using the built-in basic_cube set. Verify that each tile displays correctly based on its neighbors. Erase a tile from the middle and verify all neighbors update in the same frame. Verify isolated, end cap, straight, outer corner, inner corner, and L-shape scenarios per spec.md US1 acceptance scenarios.

### Implementation for User Story 1

- [X] T005 [US1] Implement TileSetManager core in `scripts/map_editor/tile_set_manager.gd` — properties: `tile_sets: Dictionary` (String→TileSetResource), `active_tile_set: String`, `cell_sets: Dictionary` (Vector3i→String tracking which tile set each cell belongs to per data-model.md GridMap Mapping). Methods: `init(grid_map: GridMap)` storing GridMap reference and creating+registering the built-in "basic_cube" tile set (single cube mesh for all 47 configs, item IDs 1–15 per data-model.md MeshLibrary Items), `paint_cell(cell: Vector3i)` assigning active tile set to cell in `cell_sets` then calling AutoTiler.compute_bitmask + get_variant + GridMap.set_cell_item for the cell and all affected neighbors (up to 8 via `get_affected_neighbors`), `erase_cell(cell: Vector3i)` removing cell from `cell_sets` + GridMap.set_cell_item(INVALID_CELL_ITEM) then recalculating neighbor bitmasks, `recalculate_all()` recomputing bitmasks for every cell in `cell_sets`, `rebuild_mesh_library() -> MeshLibrary` delegating to MeshLibraryBuilder.build_library(), `set_active(name: String)` changing active tile set, `get_active() -> TileSetResource`, `get_cell_tile_set(cell: Vector3i) -> String`, `get_tile_set_names() -> Array[String]`. Signals: `tile_set_imported(name: String)`, `tile_set_changed(name: String)`, `tile_set_updated(name: String)`
- [X] T006 [US1] Modify TilePainter to delegate to TileSetManager in `scripts/map_editor/tile_painter.gd` — change `paint_at(cell: Vector3i)` to call `TileSetManager.paint_cell()` instead of directly calling `GridMap.set_cell_item()`, change `erase_at(cell: Vector3i)` to call `TileSetManager.erase_cell()` instead of directly calling `GridMap.set_cell_item(INVALID_CELL_ITEM)`. TilePainter receives a TileSetManager reference (set by MapEditor)
- [X] T007 [US1] Update MapEditor orchestration in `scenes/map_editor/map_editor.gd` and `scenes/map_editor/map_editor.tscn` — instantiate TileSetManager, call `init()` with GridMap reference, pass TileSetManager reference to TilePainter, assign rebuilt MeshLibrary to GridMap via `grid_map.mesh_library = tile_set_manager.rebuild_mesh_library()`. Ensure auto-tiling works with the built-in basic_cube tile set on paint/erase operations

**Checkpoint**: Auto-tile placement is fully functional with basic_cube. Designer can paint/erase and see correct variant selection. This is the MVP.

---

## Phase 4: User Story 2 — Import Tile Models from Blender (Priority: P2)

**Goal**: Designer exports tile variant meshes from Blender as .glb, imports them into the editor, assigns each mesh to a neighbor configuration slot via a visual drag-and-drop UI, and paints with the custom tile set.

**Independent Test**: Create a simple tile set in Blender (at minimum: isolated, straight, outer corner, inner corner variants), export as .glb, import into the editor, assign meshes to config slots, and verify all variants appear correctly when painting. Verify size warnings for non-conforming meshes. Verify error placeholder for unassigned config slots.

### Implementation for User Story 2

- [X] T008 [P] [US2] Implement TileSetImporter in `scripts/map_editor/tile_set_importer.gd` — `load_glb(path: String) -> Array[Dictionary]` using GLTFDocument + GLTFState to load .glb file and walk scene tree for MeshInstance3D children, returning `[{name: String, mesh: Mesh}]` per mesh found (per research.md R-001). `validate_mesh_size(mesh: Mesh, cell_size: Vector3) -> bool` checking mesh AABB fits within grid cell dimensions. `get_size_warnings(meshes: Array[Dictionary], cell_size: Vector3) -> Array[String]` returning warning messages for non-conforming meshes (FR-014). `copy_glb_to_assets(source_path: String) -> String` copying .glb to `assets/tile_sets/` directory, returning new path. Use `push_error()` on invalid imports per Constitution XII
- [X] T009 [P] [US2] Create TileAssignmentDialog scene and script in `scenes/map_editor/tile_assignment_dialog.tscn` and `scenes/map_editor/tile_assignment_dialog.gd` — visual assignment UI showing imported meshes on the left panel and 47 configuration slots (with neighbor pattern icons) on the right panel. Support drag-and-drop of meshes onto config slots. Display preview of assigned mesh per slot. Display size warnings from TileSetImporter. Include an editable tile set name field at the top of the dialog, pre-filled with the .glb filename (sans extension). `open(meshes: Array[Dictionary], tile_set: TileSetResource, default_name: String)` populates the UI. On confirm: set `tile_set.tile_set_name` from the name field before calling `assign_mesh()`. On confirm: calls `tile_set.assign_mesh()` for each assignment, emits `assignment_confirmed(tile_set: TileSetResource)`. On cancel: emits `assignment_cancelled()`. Mark missing/unassigned slots visually as warnings (FR-008)
- [X] T010 [US2] Add import and register methods to TileSetManager in `scripts/map_editor/tile_set_manager.gd` — `import_tile_set(glb_path: String) -> TileSetResource` using TileSetImporter to load .glb, extract meshes, copy to assets, create a new TileSetResource with extracted meshes populated, setting default `tile_set_name` to the .glb filename without extension (e.g., `cliff_tiles.glb` → `"cliff_tiles"`). Pass this as `default_name` when opening TileAssignmentDialog. `register_tile_set(tile_set: TileSetResource)` adding the completed tile set to `tile_sets` dictionary, assigning `item_id_offset` (next available block of 15 per data-model.md MeshLibrary Items), calling `AutoTiler.build_lookup_table()`, rebuilding MeshLibrary, updating GridMap. Emit `tile_set_imported` signal. Save tile set definition JSON to `assets/tile_sets/` via `TileSetResource.save_to_file()`
- [X] T011 [US2] Wire import flow in MapEditor in `scenes/map_editor/map_editor.gd` and `scenes/map_editor/map_editor.tscn` — add "Import Tile Set" button to the editor UI, open FileDialog filtered for .glb files on click. On file selected: call `TileSetManager.import_tile_set()` to get meshes, then open TileAssignmentDialog via `dialog.open()`. Connect `assignment_confirmed` signal to `TileSetManager.register_tile_set()`. Connect `assignment_cancelled` to close dialog. Add TileAssignmentDialog node to the scene tree

**Checkpoint**: Designer can import .glb tile sets from Blender, assign meshes to configuration slots, and paint with custom tile sets. Error placeholders appear for missing configs.

---

## Phase 5: User Story 3 — Multiple Tile Sets in One Map (Priority: P3)

**Goal**: Designer switches between multiple loaded tile sets in the palette, paints with each, auto-tiling applies independently per tile set, and maps save/load with tile set identity per cell. V1 maps auto-migrate.

**Independent Test**: Load two different tile sets (e.g., basic_cube + an imported set), paint regions with each, verify independent auto-tiling. Save the map, reload it, verify 100% visual fidelity. Load a V1 map from 001-map-editor and verify it auto-migrates to basic_cube with identical appearance.

### Implementation for User Story 3

- [X] T012 [P] [US3] Add tile palette UI to MapEditor in `scenes/map_editor/map_editor.tscn` and `scenes/map_editor/map_editor.gd` — display all loaded tile sets as selectable items in a palette panel. Clicking a tile set calls `TileSetManager.set_active()` and emits `tile_set_changed`. Visual indicator showing which tile set is currently active. Update palette dynamically when `tile_set_imported` signal fires. Support palette click input per contracts/editor-api.md input mapping
- [X] T013 [P] [US3] Extend MapSerializer for V2 format and V1 migration in `scripts/map_editor/map_serializer.gd` — modify `save_map(grid_map: GridMap, tile_set_manager: TileSetManager, path: String) -> Error` to write V2 JSON format: `version: 2`, `cell_size`, `tile_sets` array (from TileSetManager.get_tile_set_names()), `cells` array with `{x, y, z, tile_set}` per cell (reading tile_set from TileSetManager.cell_sets). Modify `load_map(grid_map: GridMap, tile_set_manager: TileSetManager, path: String) -> Error` to detect version: if V1, auto-migrate all cells to "basic_cube" tile set (per research.md R-004), populate TileSetManager.cell_sets from loaded data, call TileSetManager.recalculate_all(). Validate all referenced tile sets exist, `push_error()` for missing tile sets. Signal: `map_migrated(path: String, from_version: int)`. Follow V2 validation rules from data-model.md
- [X] T014 [P] [US3] Add re-import support to TileSetManager in `scripts/map_editor/tile_set_manager.gd` — when `import_tile_set()` is called with a .glb whose tile set name already exists, open TileAssignmentDialog with the new meshes and previous assignments pre-populated so the designer can adjust before confirming (per quickstart.md re-import flow). On confirmation: replace the existing tile set's meshes and assignments in-place (FR-018), rebuild lookup table via `AutoTiler.build_lookup_table()`, rebuild MeshLibrary, recalculate all cells using that tile set. Emit `tile_set_updated` signal. Load previously saved tile set definitions from `assets/tile_sets/*.json` on editor startup so tile sets persist between sessions
- [X] T015 [US3] Wire save/load with TileSetManager in `scenes/map_editor/map_editor.gd` — update existing save/load button handlers to pass TileSetManager reference to MapSerializer.save_map() and MapSerializer.load_map(). On load: call TileSetManager.recalculate_all(), update tile palette UI, reassign MeshLibrary to GridMap. Handle and display errors for missing tile sets. Connect `map_migrated` signal to show migration notification to designer

**Checkpoint**: All user stories are independently functional. Multiple tile sets coexist, maps save/load with tile set identity, and V1 maps auto-migrate.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Validation, error handling hardening, and final verification across all stories

- [X] T016 [P] Add runtime validation and fail-loud error handling across all scripts per Constitution XII — assert bitmask lookup table has exactly 47 entries in AutoTiler.build_lookup_table(), `push_error()` on invalid .glb imports in TileSetImporter, `push_error()` on missing tile set references during map load in MapSerializer, `push_error()` on duplicate tile set names in TileSetManager.register_tile_set(), validate tile set definition JSON schema on load in TileSetResource.load_from_file(). Verify error placeholder (magenta box) displays for every missing variant configuration (FR-009, no silent substitution)
- [X] T017 Run quickstart.md validation scenarios — execute all validation checklists from quickstart.md: auto-tile correctness (isolated, adjacent, L-shape, 2x2, erase-from-middle, winding path), import pipeline (.glb import, assignment, missing slots, oversized mesh warning), multiple tile sets (palette switching, independent auto-tiling, no cross-set interaction), save/load (round-trip fidelity, V1 migration, missing tile set error), error placeholder visibility

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies — can start immediately
- **Foundational (Phase 2)**: Depends on Setup completion — BLOCKS all user stories
- **User Story 1 (Phase 3)**: Depends on Foundational phase completion
- **User Story 2 (Phase 4)**: Depends on User Story 1 (needs working paint/erase to test imported tile sets)
- **User Story 3 (Phase 5)**: Depends on User Story 2 (needs import pipeline to have multiple tile sets)
- **Polish (Phase 6)**: Depends on all user stories being complete

### User Story Dependencies

- **User Story 1 (P1)**: Can start after Foundational (Phase 2) — No dependencies on other stories. This is the MVP.
- **User Story 2 (P2)**: Can start after User Story 1 — Needs working auto-tile painting to verify imported tile sets function correctly
- **User Story 3 (P3)**: Can start after User Story 2 — Needs import pipeline to load multiple tile sets for testing. Map serialization (V2 + migration) could theoretically start after Foundational, but cannot be fully tested until multiple tile sets are available.

### Within Each User Story

- Core data/manager before UI wiring
- Manager methods before MapEditor integration
- Story complete before moving to next priority

### Parallel Opportunities

- **Phase 2**: T002, T003, T004 are all on separate files — full parallel execution
- **Phase 4 (US2)**: T008, T009 are on separate files — parallel execution. T010 depends on T008. T011 depends on T009 + T010
- **Phase 5 (US3)**: T012, T013, T014 are on separate files — parallel execution. T015 depends on T013 + T014

---

## Parallel Examples

### Phase 2 (Foundational) — All 3 tasks in parallel:

```
Task: "Implement TileSetResource data class in scripts/map_editor/tile_set_resource.gd"
Task: "Implement AutoTiler utility in scripts/map_editor/auto_tiler.gd"
Task: "Extend MeshLibraryBuilder in scripts/map_editor/mesh_library_builder.gd"
```

### Phase 4 (US2) — First 2 tasks in parallel:

```
Task: "Implement TileSetImporter in scripts/map_editor/tile_set_importer.gd"
Task: "Create TileAssignmentDialog in scenes/map_editor/tile_assignment_dialog.tscn + .gd"
```

### Phase 5 (US3) — First 3 tasks in parallel:

```
Task: "Add tile palette UI in scenes/map_editor/map_editor.tscn + .gd"
Task: "Extend MapSerializer for V2 format in scripts/map_editor/map_serializer.gd"
Task: "Add re-import support to TileSetManager in scripts/map_editor/tile_set_manager.gd"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup (create directory)
2. Complete Phase 2: Foundational (TileSetResource, AutoTiler, MeshLibraryBuilder)
3. Complete Phase 3: User Story 1 (TileSetManager, TilePainter, MapEditor wiring)
4. **STOP and VALIDATE**: Paint tiles with basic_cube, verify auto-tiling correctness
5. Demo: Working auto-tile editor with built-in cube set

### Incremental Delivery

1. Setup + Foundational → Foundation ready
2. Add User Story 1 → Test auto-tiling with basic_cube → Demo (MVP!)
3. Add User Story 2 → Test Blender import pipeline → Demo (custom tile sets!)
4. Add User Story 3 → Test multi-set maps + save/load → Demo (full feature!)
5. Polish → Validate all quickstart.md scenarios → Complete

---

## Notes

- [P] tasks = different files, no dependencies on incomplete tasks
- [Story] label maps task to specific user story for traceability
- Each user story should be independently completable and testable
- Commit after each task or logical group
- Stop at any checkpoint to validate story independently
- No test tasks generated — spec uses manual in-editor testing with runtime asserts
- The 47-entry bitmask lookup table in T003 is the most complex single task — reference research.md R-003 for the complete 15-shape rotation table
- TileSetManager.cell_sets (Dictionary[Vector3i, String]) is the critical external tracking structure since GridMap has no native tile set identity concept
