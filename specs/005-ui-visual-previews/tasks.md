# Tasks: UI Visual Previews for Tile Set Importer

**Input**: Design documents from `/specs/005-ui-visual-previews/`
**Prerequisites**: plan.md (required), spec.md (required), research.md, data-model.md, contracts/ui-api.md

**Tests**: Not requested — manual visual testing per quickstart.md.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Project initialization and basic structure

- [X] T001 Configure monospace font (JetBrains Mono or default) in project settings for UI use

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core logic and utility that MUST be complete before user stories can be implemented

- [X] T002 Implement `ThumbnailGenerator` utility in `scripts/map_editor/thumbnail_generator.gd` — static method to render `ArrayMesh` to `Texture2D` by instantiating an internal `SubViewport` with a dedicated `Camera3D` and `DirectionalLight3D`.

**Checkpoint**: Foundation ready - UI implementation can now begin

---

## Phase 3: User Story 1 - Visual Orientation Guidance (Priority: P1) 🎯 MVP

**Goal**: Display ASCII connection diagrams for each configuration slot

**Independent Test**: Open the Tile Assignment Dialog; verify each slot shows a 3x3 ASCII diagram above its name

### Implementation for User Story 1

- [X] T003 [P] [US1] Update `scenes/map_editor/tile_assignment_dialog.tscn` to add a `Label` for the ASCII diagram inside each slot button's layout
- [X] T004 [US1] Update `scenes/map_editor/tile_assignment_dialog.gd` to include the `ASCII_DIAGRAMS` constant dictionary from `ui-api.md`
- [X] T005 [US1] Update `_update_slot_button_text` in `scenes/map_editor/tile_assignment_dialog.gd` to populate and style the new ASCII labels with monospace font

**Checkpoint**: User Story 1 complete - Artists have visual orientation guidance

---

## Phase 4: User Story 2 - Mesh Thumbnail Previews (Priority: P2)

**Goal**: Show a 3D preview image of the selected mesh

**Independent Test**: Select a mesh in the import list; verify a visual preview appears in the sidebar

### Implementation for User Story 2

- [X] T006 [P] [US2] Update `scenes/map_editor/tile_assignment_dialog.tscn` to add a `TextureRect` preview panel in the left sidebar
- [X] T007 [US2] Update `_on_mesh_selected` in `scenes/map_editor/tile_assignment_dialog.gd` to trigger `ThumbnailGenerator` and update the preview panel
- [X] T008 [US2] Implement a simple dictionary-based cache in `scenes/map_editor/tile_assignment_dialog.gd` to store generated thumbnails by mesh name

**Checkpoint**: User Story 2 complete - Mesh previews are functional and performant

---

## Phase 5: Polish & Cross-Cutting Concerns

**Purpose**: Final refinements and validation

- [X] T009 Refine `tile_assignment_dialog.tscn` layout to ensure the diagrams and previews are readable at 1280x720 resolution
- [X] T010 Add "No Preview" placeholder image logic for meshes that fail to render
- [X] T011 Run quickstart.md validation checklist

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies - can start immediately
- **Foundational (Phase 2)**: Depends on Phase 1 completion
- **User Stories (Phase 3+)**: All depend on Phase 2 completion
- **Polish (Final Phase)**: Depends on all user stories being complete

### User Story Dependencies

- **User Story 1 (P1)**: Independent of US2
- **User Story 2 (P2)**: Independent of US1 but depends on the same dialog scene

### Parallel Opportunities

- T003 (US1) and T006 (US2) can run in parallel as they touch different UI nodes
- T004 and T005 can be worked on together by one developer

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1 & 2
2. Complete Phase 3: User Story 1
3. **STOP and VALIDATE**: Verify ASCII diagrams are correct

### Incremental Delivery

1. Foundation ready (T001-T002)
2. Add Diagrams (T003-T005) -> Test (MVP!)
3. Add Previews (T006-T008) -> Test
4. Final Polish (T009-T011)

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- Focus on monospace alignment for FR-002
- Ensure caching (T008) is efficient to meet the 100ms requirement (SC-003)
