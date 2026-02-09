# Feature Specification: Auto-Tiling for Grid Map

**Feature Branch**: `002-auto-tiling`
**Created**: 2026-02-09
**Status**: Draft
**Input**: User description: "I would now like to add an auto tiling feature to the grid map. instead of just a cube ill need to be able to create seamless cliffs or buildings. i want to create these models in blender."

## User Scenarios & Testing *(mandatory)*

### User Story 1 — Auto-Tile Placement with Neighbor-Aware Variants (Priority: P1)

A map designer paints tiles on the grid just as they do today (left-click / drag), but instead of every tile appearing as a plain cube, the editor automatically selects the correct visual variant based on neighboring tiles. The system checks all eight surrounding tiles — four cardinal directions always, and four diagonals only when both adjacent cardinal neighbors are also present. For example, when the designer paints a row of cliff tiles, end pieces cap the row, straight segments fill the middle, corners form where the row turns, and inner corners fill where diagonals connect through two cardinal neighbors. As the designer adds or removes adjacent tiles, surrounding tiles update their appearance in real time to stay seamless.

**Why this priority**: This is the core value of the feature — without automatic variant selection, the designer would need to manually pick and rotate every piece, making seamless environments impractical.

**Independent Test**: Can be fully tested by painting a cluster of tiles of the same type and verifying that each tile displays the correct variant (corner, edge, straight, end cap, isolated, inner corner, etc.) based on its neighbors.

**Acceptance Scenarios**:

1. **Given** the editor is open with an auto-tile set loaded, **When** the designer places a single tile, **Then** it appears as the "isolated" variant (no neighbors).
2. **Given** a single tile exists, **When** the designer places an adjacent tile, **Then** both tiles update to the correct variant (e.g., two adjacent tiles become "end cap" variants facing each other).
3. **Given** a cluster of tiles exists, **When** the designer removes a tile from the middle, **Then** all affected neighbors update their variants to reflect the new gap.
4. **Given** tiles are placed in an L-shape, **Then** the corner tile displays the outer "corner" variant and straight segments display correctly with appropriate orientation.
5. **Given** a 2x2 block of tiles exists, **Then** each tile displays an inner corner variant because both adjacent cardinal neighbors and the shared diagonal are all present.
6. **Given** two tiles share a diagonal but do NOT share both adjacent cardinal neighbors, **Then** the diagonal connection is ignored and the tiles do not display inner-corner variants.

---

### User Story 2 — Import Tile Models from Blender (Priority: P2)

A map designer creates a set of tile variant meshes in Blender (e.g., cliff edge, cliff inner corner, cliff straight, etc.), exports them, and imports the meshes into the editor. The editor presents a visual assignment interface where the designer drag-and-drops each imported mesh onto the corresponding neighbor configuration slot (e.g., "outer corner", "straight", "inner corner"). Once assigned, the tile set is available for auto-tile painting.

**Why this priority**: The auto-tiling system needs actual tile models to display. Without a pipeline to bring Blender-authored models into the editor, the feature cannot produce visual results beyond placeholder shapes.

**Independent Test**: Can be fully tested by creating a simple tile set in Blender (at minimum: isolated, straight, outer corner, inner corner variants), exporting it, importing into the editor, and verifying all variants appear correctly in the tile palette.

**Acceptance Scenarios**:

1. **Given** the designer has exported meshes from Blender, **When** they import them into the editor, **Then** all meshes are listed and the visual assignment interface opens showing each configuration slot.
2. **Given** the assignment interface is open, **When** the designer drag-and-drops a mesh onto a configuration slot, **Then** the slot displays a preview of the assigned mesh and marks the configuration as filled.
3. **Given** all required configuration slots have been assigned, **When** the designer confirms the tile set, **Then** it appears in the tile palette ready for painting.
3. **Given** a tile variant mesh does not conform to the expected grid cell dimensions, **When** it is imported, **Then** the editor displays a warning identifying the non-conforming piece.

---

### User Story 3 — Multiple Tile Sets in One Map (Priority: P3)

A map designer wants to use different tile sets on the same map — for example, cliff tiles for terrain edges and building wall tiles for structures. The designer can switch between loaded tile sets in the palette and paint with each. Auto-tiling rules apply independently per tile set (cliff tiles auto-tile with other cliff tiles, building tiles with other building tiles).

**Why this priority**: Real maps require variety. Without multiple tile sets, the designer is limited to a single material or theme, severely constraining map expressiveness.

**Independent Test**: Can be fully tested by loading two different tile sets, painting regions with each, and verifying that each set auto-tiles independently without interfering with the other.

**Acceptance Scenarios**:

1. **Given** two tile sets are loaded (e.g., "cliff" and "building"), **When** the designer selects "cliff" and paints, **Then** only cliff variants are placed and auto-tiling considers only neighboring cliff tiles.
2. **Given** cliff tiles and building tiles are adjacent on the map, **Then** each set treats the other as empty space for auto-tiling purposes (no cross-set variant matching).
3. **Given** multiple tile sets are loaded, **When** the designer switches between them in the palette, **Then** the active set changes and subsequent paint strokes use the newly selected set.

---

### Edge Cases

- What happens when a tile set is imported with missing variants (e.g., no inner corner piece)? The editor should display a highly visible error placeholder (distinct shape and color that cannot be mistaken for a real tile) for any missing variant, making gaps in the tile set immediately obvious during painting.
- What happens when a tile has neighbors on all eight relevant sides? The system should display the "center/surrounded" variant if one exists in the set, or the error placeholder if it does not.
- What happens when a previously imported tile set file is moved or deleted? The editor should display a clear error when loading a map that references a missing tile set, and show error placeholder geometry for affected tiles.
- What happens when the designer erases a tile that causes a chain of neighbor updates? All affected tiles should update within the same visual frame with no flickering or intermediate states visible.
- What happens when the designer saves and loads a map that uses auto-tiles? The map file must preserve which tile set each cell uses, and on load, all auto-tile variants must be recalculated correctly.
- What happens when the tile set only contains a subset of the 47 possible configurations? Every missing configuration displays the error placeholder — no silent substitution of similar variants.
- What happens when an existing map from the plain-tile editor (001) is loaded? The map auto-migrates: all plain cube tiles are assigned to the built-in "basic cube" tile set. The map looks identical to before.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The editor MUST automatically select and display the correct tile variant based on the blob auto-tile algorithm: always check 4 cardinal neighbors; check each diagonal neighbor only when both of its adjacent cardinal neighbors are present.
- **FR-002**: When a tile is placed or removed, the editor MUST update the variant of all affected neighboring tiles (up to 8 surrounding cells) in real time.
- **FR-003**: The editor MUST automatically orient (rotate) tile variants to match their neighbor configuration without manual rotation by the designer.
- **FR-004**: The auto-tile system MUST support up to 47 unique neighbor configurations per tile set (the standard blob tileset pattern).
- **FR-005**: Tile variants that differ only by rotation MUST reuse the same mesh rotated by the system, reducing the number of unique meshes the designer needs to create.
- **FR-006**: The editor MUST support importing tile meshes authored in Blender via standard 3D exchange formats and provide a visual assignment interface where the designer drag-and-drops each mesh onto its corresponding neighbor configuration slot.
- **FR-007**: Each tile set SHOULD contain variants for all 47 configurations. At minimum, the set MUST provide: isolated, end cap, straight, outer corner, T-junction, crossroads/center, and inner corner variants.
- **FR-008**: The editor MUST display a warning when an imported tile set is missing any variant configurations, identifying which are absent.
- **FR-009**: When a tile's neighbor configuration maps to a missing variant, the editor MUST display a highly visible error placeholder that is visually distinct from any real tile (e.g., bright contrasting color, unmistakable shape). The system MUST NOT silently substitute a similar variant.
- **FR-010**: The editor MUST allow the designer to switch between multiple loaded tile sets via the tile palette.
- **FR-011**: Auto-tiling MUST apply independently per tile set — tiles of one set do not influence the variant selection of a different set.
- **FR-012**: The map save format MUST preserve tile set identity for each cell, so maps load with correct auto-tile associations.
- **FR-013**: On map load, the editor MUST recalculate all auto-tile variants to ensure visual correctness.
- **FR-014**: The editor MUST validate that imported tile variant meshes fit within the grid cell dimensions and warn the designer about any that do not.
- **FR-015**: The editor MUST support the existing paint (left-click/drag) and erase (right-click/drag) controls from the map editor for auto-tile placement and removal.
- **FR-016**: The editor MUST include a built-in "basic cube" tile set that uses a single cube mesh for all 47 configurations, preserving the appearance of maps created with the original plain-tile editor.
- **FR-017**: Existing maps created with the plain-tile editor (001-map-editor) MUST auto-migrate on load to use the built-in "basic cube" tile set with no manual intervention required.
- **FR-018**: The editor MUST support re-importing a tile set that is already in use on the map. Re-importing MUST replace the existing variant meshes in-place and recalculate all tiles on the map that use that tile set.

### Key Entities

- **Tile Set**: A named collection of tile variant meshes that belong together thematically (e.g., "cliff", "building wall"). Contains tile variants mapped to specific neighbor configurations. Supports up to 47 unique configurations via the blob auto-tile pattern.
- **Tile Variant**: A single 3D mesh within a tile set, representing a specific neighbor configuration (e.g., outer corner, straight, inner corner). Multiple configurations may share the same mesh at different rotations.
- **Neighbor Configuration**: The pattern of occupied/empty neighbors for a given cell, evaluated using the blob algorithm: 4 cardinal directions are always checked; each diagonal is only checked when both adjacent cardinals are present. This yields up to 47 unique configurations.
- **Tile Palette**: The UI element that displays available tile sets and allows the designer to select which set to paint with.
- **Error Placeholder**: A visually distinctive marker (unmistakable color and shape) displayed when a tile's neighbor configuration has no matching variant in the tile set. Signals to the designer that their tile set is incomplete.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A designer can paint a 20-tile winding path and have all tiles display the correct variant (inner corners, outer corners, straights, end caps) without any manual adjustment.
- **SC-002**: All neighbor-triggered variant updates complete within the same visual frame as the placement or removal action — no visible delay or flicker.
- **SC-003**: A designer can import a new tile set from Blender and begin painting with it in under 2 minutes.
- **SC-004**: Maps saved with auto-tile data load with 100% visual fidelity — every tile displays the same variant and orientation as when saved.
- **SC-005**: A designer can work with 3 or more tile sets simultaneously on a single map without cross-set interference or visual artifacts.
- **SC-006**: The editor correctly identifies and warns about 100% of missing variants when importing an incomplete tile set.
- **SC-007**: A complete tile set requires the designer to model no more than 15 unique meshes (with the system handling rotations to cover all 47 configurations).
- **SC-008**: Every missing tile variant is immediately visible during painting — 0% of missing configurations go unnoticed by the designer.

## Clarifications

### Session 2026-02-09

- Q: How should the editor know which mesh corresponds to which of the 47 neighbor configurations? → A: Visual assignment UI — designer imports raw meshes, then assigns each to a configuration slot in-editor via drag-and-drop.
- Q: Can plain tiles (from 001-map-editor) and auto-tiles coexist on the same map? → A: The original cube becomes a built-in tile set. Auto-tiling replaces the plain cube system, and existing maps auto-migrate to use a "basic cube" tile set that uses a single cube mesh for all 47 configurations.
- Q: Can the designer re-import a tile set to update changed variants on an existing map? → A: Yes, re-importing replaces variants in-place and recalculates all affected tiles on the map.

## Assumptions

- This feature builds on and replaces the plain-tile system from feature 001-map-editor. The paint/erase interaction model, camera controls, and save/load architecture are already in place. The original cube is packaged as a built-in "basic cube" tile set, so all tiles go through the auto-tile system. Existing maps auto-migrate on load.
- The auto-tiling model uses the blob algorithm: 4 cardinal neighbors are always checked, and each diagonal neighbor is only considered when both of its adjacent cardinal neighbors are present. This produces up to 47 unique configurations per tile set.
- Rotational symmetry reduces the number of unique meshes the designer needs to create in Blender to 15 per complete tile set. The editor handles rotation automatically. Two of these 15 are mirror-pair shapes (T-junction with corner on left vs right side) that cannot be achieved by Y-rotation alone.
- Tile variant meshes are exported from Blender in a standard 3D format (e.g., .glb/.gltf). The editor does not rely on naming conventions — the designer visually assigns each mesh to a configuration slot via drag-and-drop in the editor's assignment UI.
- All tile variants within a set are designed to fit a uniform grid cell size. The editor validates this on import.
- Auto-tiling operates on a single horizontal layer. Vertical stacking (e.g., multi-story buildings, cliff heights) reuses the same auto-tiling logic per layer, with each layer tiling independently.
- The designer is responsible for authoring visually seamless meshes in Blender. The editor handles selection and rotation of the correct variant but does not modify mesh geometry.
- Missing variants are never silently substituted. The editor always shows a loud error placeholder so the designer knows exactly which configurations their tile set is missing.
