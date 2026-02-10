# Feature Specification: Editor Tile Refinements

**Feature Branch**: `003-editor-tile-refinements`
**Created**: 2026-02-10
**Status**: Draft
**Input**: User description: "I have a few small changes to make: 1. when painting the blocks appear higher up on the screen Y axis than the mouse is please move the cell being painted more inline with the mouse. 2. please rewrite the tile set importer to take .res ArrayMeshes. It looks like I can already automatically export those from the blender file. you can find them here: assets\tile_sets\TileSet_0_Basic 3. the tile size has changed to be 16m^3 please update necessary files including placeholder mesh."

## User Scenarios & Testing *(mandatory)*

### User Story 1 — Accurate Paint Cursor Alignment (Priority: P1)

When the map designer clicks or drags on the grid to paint tiles, the placed tile appears at the position the mouse cursor is pointing at rather than shifted upward on screen. The tile's visual footprint aligns with where the cursor intersects the ground plane, so what the designer clicks is what they get.

**Why this priority**: Painting accuracy is the most fundamental editor interaction. If tiles appear in a different location than where the user clicks, the editor feels broken and is unusable for precise map building.

**Independent Test**: Can be fully tested by opening the editor, painting a single tile, and verifying the tile appears directly under the cursor rather than offset above it.

**Acceptance Scenarios**:

1. **Given** the editor is open with the default tile set, **When** the designer clicks on a point on the grid, **Then** the painted tile's visual position aligns with the cursor's intersection on the ground plane (no visible vertical offset).
2. **Given** the designer is dragging to paint a row of tiles, **When** they follow a straight horizontal line with the cursor, **Then** each tile appears directly under the cursor as it moves, not shifted upward.
3. **Given** tiles have been painted, **When** the designer views them from different camera angles, **Then** the tiles sit flush on the ground plane with no gap or hover above the surface.

---

### User Story 2 — Import Tile Sets from .res ArrayMesh Files (Priority: P2)

Instead of importing tile meshes from .glb files, the editor loads tile variant meshes from Godot .res ArrayMesh files that are automatically exported from Blender. The designer points the importer at a folder containing .res files (e.g., `assets/tile_sets/TileSet_0_Basic/`), and the editor reads each .res file as an individual mesh variant. The existing assignment workflow (mapping meshes to neighbor configurations) continues to work as before.

**Why this priority**: The designer's Blender pipeline already produces .res ArrayMesh files automatically. Switching to .res import eliminates the manual .glb export step and uses the files that are already available, streamlining the workflow.

**Independent Test**: Can be fully tested by placing .res ArrayMesh files in a tile set folder, importing the folder in the editor, and verifying all meshes appear in the assignment dialog with correct names.

**Acceptance Scenarios**:

1. **Given** a folder of .res ArrayMesh files exists (e.g., `assets/tile_sets/TileSet_0_Basic/`), **When** the designer imports that folder, **Then** each .res file is loaded and appears as a named mesh in the assignment interface.
2. **Given** a tile set has been imported from .res files, **When** the designer assigns meshes to configuration slots and paints tiles, **Then** the correct mesh variants appear on the grid with auto-tiling behavior intact.
3. **Given** the designer reimports a tile set folder after updating meshes in Blender, **When** the import completes, **Then** all existing tiles on the map update to show the new mesh geometry.
4. **Given** a .res file in the folder is corrupted or not an ArrayMesh, **When** the import runs, **Then** that file is skipped with a warning and remaining valid meshes are still imported.

---

### User Story 3 — 16-Meter Tile Size (Priority: P2)

The grid tile size changes from the current 1 meter to 16 meters per cell in all three dimensions. The placeholder cube mesh scales to fill the full 16m cell. All existing editor functionality (painting, erasing, auto-tiling, saving, loading) works correctly at the new scale. The camera defaults remain comfortable for navigating a grid of 16m tiles.

**Why this priority**: The tile models being created in Blender are authored at 16m scale. The grid must match so imported meshes fit correctly without any scaling adjustments.

**Independent Test**: Can be fully tested by opening the editor, painting tiles, and verifying each tile occupies a 16m×16m×16m cell with the placeholder cube filling the entire cell.

**Acceptance Scenarios**:

1. **Given** the editor is opened, **When** tiles are painted, **Then** each tile occupies a 16m×16m×16m cell on the grid.
2. **Given** the default placeholder cube tile set is active, **When** a tile is painted, **Then** the placeholder cube fills the full 16m cell with no gaps or overflow.
3. **Given** a map was previously saved at the old 1m scale, **When** it is loaded, **Then** cell positions are preserved (the grid coordinates remain the same; only the physical size per cell changes).
4. **Given** the new 16m tile size, **When** the designer navigates the map with the camera, **Then** the default camera position and zoom provide a comfortable overview of the grid.

---

### Edge Cases

- What happens when the tile set folder contains non-.res files (e.g., .json, .import files)? They should be ignored silently.
- What happens when the tile set folder is empty or missing? The import should fail gracefully with a user-facing message.
- What happens when a .res file contains a resource type other than ArrayMesh? It should be skipped with a warning.
- How does the save/load format handle the tile size change? Cell coordinates are grid indices (not world positions), so saved maps remain valid — only the visual scale changes.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The painted tile MUST appear visually aligned with the cursor's ground-plane intersection point, with no perceptible vertical offset on screen.
- **FR-002**: The tile set importer MUST load .res ArrayMesh files from a specified folder instead of .glb files.
- **FR-003**: Each .res file in the tile set folder MUST be treated as one named mesh variant, using the file name (without extension) as the mesh name.
- **FR-004**: The importer MUST silently skip non-.res files and MUST skip .res files containing non-ArrayMesh resources with a warning (`push_error`), without aborting the import of valid files.
- **FR-005**: The grid cell size MUST be 16m×16m×16m in all three dimensions.
- **FR-006**: The default placeholder cube mesh MUST be sized to fill a 16m cell.
- **FR-007**: The tile assignment dialog, auto-tiling, painting, erasing, saving, and loading MUST continue to function correctly after all three changes.
- **FR-008**: Previously saved map files MUST remain loadable (cell coordinates are grid indices, not affected by cell size changes).

### Key Entities

- **Tile Set Folder**: A directory containing .res ArrayMesh files that represent the mesh variants for one tile set. Replaces the single .glb file as the import source.
- **Cell Size**: The physical dimensions of one grid cell, changing from 1m³ to 16m³. Affects visual scale but not grid coordinate addressing.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Painted tiles appear within 1 pixel of the cursor's screen position (no visible vertical misalignment).
- **SC-002**: A folder of 15+ .res ArrayMesh files imports successfully with all meshes available in the assignment dialog.
- **SC-003**: The placeholder cube fills the full 16m cell with no visible gap at cell boundaries.
- **SC-004**: All existing editor operations (paint, erase, auto-tile, save, load, reimport) work correctly at 16m tile scale.

## Assumptions

- The .res ArrayMesh files are Godot binary resource files that can be loaded with `ResourceLoader.load()`.
- The mesh names in .res files are derived from the file name (e.g., `terrainset_1_Plane_001.res` becomes mesh name `terrainset_1_Plane_001`).
- The camera start position may need proportional adjustment to the new 16m scale to maintain a comfortable view, but the exact position is left to implementation.
- The paint offset issue is caused by the GridMap's vertical cell centering — cells are visually centered on Y=0 rather than sitting on top of it. The fix involves adjusting either the centering behavior or the ground-plane intersection offset.
