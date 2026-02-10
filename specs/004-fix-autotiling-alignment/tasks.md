# Tasks: Fix Autotiling Mesh Alignment

**Input**: Design documents from `/specs/004-fix-autotiling-alignment/`
**Prerequisites**: plan.md (required), spec.md (required), research.md, data-model.md, contracts/editor-api.md

**Tests**: Not requested — manual visual testing per quickstart.md.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: No new infrastructure needed — this feature refines existing map editor logic.

*(No tasks in this phase)*

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core logic and raycast refinements that MUST be complete before user stories can be verified.

- [x] T001 Update `_ground_plane` height to `0.01` in `scripts/map_editor/tile_painter.gd` — Add epsilon to ensure raycast intersections map consistently to Y=0. See research.md R-003.
- [x] T002 Update GridMap orientation indices in `scripts/map_editor/auto_tiler.gd` — Use indices `0, 22, 10, 16` for Y-axis rotations. See research.md R-001 and contracts/editor-api.md.

**Checkpoint**: Foundation ready — coordinate system and raycast precision issues resolved.

---

## Phase 3: User Story 1 - Diagnostic & Fix of Misaligned Tiles (Priority: P1) 🎯 MVP

**Goal**: Align autotiling bitmasks and orientation mapping to a consistent "South-Heavy" standard to fix flipping and height errors.

**Independent Test**: Paint a straight line and an L-junction; verify meshes align seamlessly with correct rotations.

### Implementation for User Story 1

- [x] T003 [US1] Update `CANONICAL_BITMASKS` in `scripts/map_editor/auto_tiler.gd` — Align the 15 canonical bitmasks to the South-Heavy baseline defined in data-model.md.
- [x] T004 [US1] Update `_ORIENTATION_FOR_CW_STEPS` in `scripts/map_editor/auto_tiler.gd` — Map clockwise steps to Godot 4 orientation indices for South-pointing meshes: `[0, 16, 10, 22]`. See research.md R-002.

**Checkpoint**: User Story 1 complete — autotiling logic correctly rotates meshes based on neighbor connectivity.

---

## Phase 4: User Story 2 - Blender Modeling Orientation Standards (Priority: P2)

**Goal**: Support "South-heavy" modeling conventions and provide clear UI labels matching the new standards.

**Independent Test**: Open Tile Assignment Dialog; verify labels like "End Cap (S)" and "Straight (N-S)" are present and meshes can be assigned.

### Implementation for User Story 2

- [x] T005 [US2] Update `SHAPE_LABELS` in `scenes/map_editor/tile_assignment_dialog.gd` — Rename slots to include orientation indicators (e.g., "End Cap (S)") as per contracts/editor-api.md.
- [x] T006 [US2] Update `_register_basic_cube` in `scripts/map_editor/tile_set_manager.gd` — Scale cube to 16m and ensure it is visually aligned with the bottom-center origin (may require mesh offset).

**Checkpoint**: User Story 2 complete — UI and placeholder logic align with Blender modeling standards.

---

## Phase 5: Polish & Cross-Cutting Concerns

**Purpose**: Final end-to-end validation.

- [x] T007 Run quickstart.md validation — Perform manual painting tests (isolated, line, corner, T-junction) and verify seamless alignment.

---

## Dependencies & Execution Order

### Phase Dependencies

- **Foundational (Phase 2)**: BLOCKS all user stories.
- **User Story 1 (P1)**: Depends on Foundational.
- **User Story 2 (P2)**: Depends on User Story 1 (Needs updated bitmask slots).
- **Polish (Final Phase)**: Depends on all user stories being complete.

### Parallel Opportunities

- T001 and T002 can run in parallel (different files).
- T005 and T006 can run in parallel (different files) once US1 logic is stable.

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 2: Foundational (Indices and Epsilon).
2. Complete Phase 3: User Story 1 (South-Heavy Logic).
3. **STOP and VALIDATE**: Test connectivity with existing or updated meshes.

### Incremental Delivery

1. Complete Foundational → Raycast and Rotation indices ready.
2. Add User Story 1 → Autotiling logic fixed (MVP!).
3. Add User Story 2 → UI and modeling standards aligned.
4. Run Polish → Final validation.

---

## Notes

- [P] tasks = different files, no dependencies.
- [Story] label maps task to specific user story for traceability.
- Manual visual testing (F5) is required after each user story checkpoint.
- Orientation indices `0, 22, 10, 16` are critical for Godot 4 GridMap compatibility.
