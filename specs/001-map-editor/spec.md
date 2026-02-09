# Feature Specification: Map Editor — Tile Drawing

**Feature Branch**: `001-map-editor`
**Created**: 2026-02-08
**Status**: Draft
**Input**: User description: "I want to build an RTS game. As a first step, I want to build a map editor starting with a simple ui that draws tiles of land in empty space. I think we might want to use the GridMap node."

## User Scenarios & Testing *(mandatory)*

### User Story 1 — Paint Land Tiles (Priority: P1)

A map designer opens the map editor and sees an empty void. They click or click-and-drag on the grid to place land tiles. Each placed tile is immediately visible, giving the designer real-time visual feedback as they sculpt terrain. This is the foundational interaction — without it, no map can be created.

**Why this priority**: Placing land tiles is the single most essential action in a map editor. Every other feature depends on this capability existing first.

**Independent Test**: Can be fully tested by opening the editor, clicking on empty cells, and verifying that land tiles appear at the clicked positions.

**Acceptance Scenarios**:

1. **Given** the map editor is open with an empty grid, **When** the designer left-clicks on an empty cell, **Then** a land tile appears at that cell position.
2. **Given** the map editor is open, **When** the designer left-clicks and drags across multiple empty cells, **Then** land tiles appear in all cells the cursor passes over.
3. **Given** a cell already contains a land tile, **When** the designer left-clicks on that cell, **Then** the cell remains unchanged (no duplicate placement or error).

---

### User Story 2 — Erase Tiles (Priority: P2)

A map designer has placed land tiles but wants to remove some. They right-click (or right-click-and-drag) over existing land tiles to erase them, returning those cells to empty space. No mode switch is needed — left-click always paints, right-click always erases.

**Why this priority**: Erasing is the natural complement to painting. Without it, any mistake forces the designer to restart, making the editor impractical for real map creation.

**Independent Test**: Can be fully tested by placing some tiles (P1), right-clicking on filled cells, and verifying they return to empty.

**Acceptance Scenarios**:

1. **Given** the editor has land tiles placed, **When** the designer right-clicks on a land tile, **Then** that tile is removed and the cell returns to empty space.
2. **Given** the designer right-clicks and drags across multiple land tiles, **Then** all tiles under the cursor are removed.
3. **Given** the designer right-clicks on an already-empty cell, **Then** nothing happens (no error or visual glitch).

---

### User Story 3 — Save and Load Maps (Priority: P3)

A map designer has built a map and wants to save their work to a file so it can be loaded later for further editing or used in the game. They also want to load a previously saved map to continue working on it.

**Why this priority**: Persistence is essential for any editor to be useful beyond a single session, but it is not needed to validate the core paint/erase interaction loop.

**Independent Test**: Can be fully tested by painting a map, saving it, closing the editor, reopening, loading the file, and verifying the map matches what was saved.

**Acceptance Scenarios**:

1. **Given** the designer has created a map with tiles, **When** they choose to save, **Then** the map data is written to a file that can be reloaded.
2. **Given** a saved map file exists, **When** the designer chooses to load it, **Then** the editor displays the map exactly as it was saved.
3. **Given** the designer loads a map, **When** they make edits and save again, **Then** the file is updated to reflect the changes.

---

### Edge Cases

- What happens when the designer attempts to paint or erase outside the defined map boundaries? The editor should ignore input outside the valid grid area without errors.
- What happens if the designer tries to load a corrupted or incompatible map file? The editor should display a clear error message and keep the current map intact.
- What happens if the designer tries to save when no tiles have been placed? The system should save an empty map without errors.
- What happens when the designer rapidly clicks or drags? The editor should handle high-frequency input without lag, missed tiles, or duplicate operations.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The editor MUST display a grid-based canvas where each cell can be either empty or land.
- **FR-002**: The editor MUST allow the designer to place land tiles by clicking on empty cells.
- **FR-003**: The editor MUST allow the designer to place land tiles by clicking and dragging across multiple cells in a single stroke.
- **FR-004**: The editor MUST erase land tiles (returning cells to empty space) when the designer right-clicks on them.
- **FR-005**: The editor MUST support right-click-and-drag erasing across multiple cells in a single stroke.
- **FR-006**: The editor MUST provide clear visual distinction between land tiles and empty space.
- **FR-007**: The editor MUST use left-click for painting and right-click for erasing with no explicit mode toggle required.
- **FR-008**: The editor MUST allow the designer to navigate the camera (pan and zoom) to view different areas of the map.
- **FR-009**: The editor MUST save map data to a file that preserves all tile positions.
- **FR-010**: The editor MUST load a previously saved map file and restore all tile positions exactly.
- **FR-011**: The editor MUST display an error message if a loaded file is invalid or corrupted, without losing the current map state.
- **FR-012**: The editor MUST ignore paint/erase input outside the valid map boundaries.

### Key Entities

- **Map**: A bounded grid of cells representing the game world layout. Has a defined width and height in cells. Each cell holds a terrain state.
- **Cell**: A single position in the map grid. Can be in one of two states: empty (void) or land. Identified by its grid coordinates.
- **Map File**: A persisted representation of the map that stores all cell states. Can be saved and loaded by the editor.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A designer can paint a contiguous landmass of 100+ tiles in under 30 seconds using click-and-drag.
- **SC-002**: All tile placements and erasures are visually reflected within the same frame they are performed (no perceptible delay).
- **SC-003**: A saved map can be loaded and visually matches the original with 100% fidelity (every cell state preserved).
- **SC-004**: The editor maintains smooth, responsive interaction (60 FPS) on maps up to 256×256 cells.
- **SC-005**: A new user can understand how to paint, erase, and save a map within 2 minutes without external documentation.

## Clarifications

### Session 2026-02-08

- Q: What camera perspective should the map editor use? → A: Perspective camera with near-isometric angle settings (not orthographic). Provides depth foreshortening while maintaining the classic angled RTS view.
- Q: How should the designer switch between painting and erasing? → A: Left-click to paint, right-click to erase. No explicit mode toggle needed.

## Assumptions

- The project is built in Godot Engine using GDScript, as established by the project constitution.
- The user has indicated a preference for the GridMap node as the underlying grid system for the editor.
- The editor uses a perspective camera at a near-isometric angle, giving an angled RTS view with natural depth foreshortening.
- Only one terrain type (land) exists in this initial version; additional terrain types are out of scope.
- The map editor is a standalone tool scene, not embedded within the gameplay runtime.
- Map dimensions (width × height) default to 64×64 cells. Exact configurability is out of scope for this iteration.
