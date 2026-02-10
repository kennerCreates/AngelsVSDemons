# Feature Specification: Fix Autotiling Mesh Alignment

**Feature Branch**: `004-fix-autotiling-alignment`  
**Created**: 2026-02-10  
**Status**: Draft  
**Input**: User description: "the autotiling feature is not working. please explore possible causes for the tiles not to be aligning. also please provide diagrams of the orientation of the tile models with respect to modeling in blender."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Diagnostic & Fix of Misaligned Tiles (Priority: P1)

As a map creator, I want the autotiling system to correctly align meshes so that my maps look visually coherent without gaps or overlapping geometry.

**Why this priority**: Correct alignment is the foundational requirement for the autotiling feature. Without it, the tool is unusable for production work.

**Independent Test**: Paint a 2x2 square and a 3-tile straight line using an autotiling tile set; all segments must meet exactly at their edges with correct rotations.

**Acceptance Scenarios**:

1. **Given** a set of correctly modeled tile variants, **When** painting an L-junction, **Then** the corner piece must be rotated such that its open faces align with its neighbors.
2. **Given** the 15 canonical tile shapes, **When** any shape is placed, **Then** its world-space rotation must match the bitmask logic's neighbor expectations.

---

### User Story 2 - Blender Modeling Orientation Standards (Priority: P2)

As a 3D artist, I want clear diagrams and guidelines on how to orient my models in Blender so that they import into the editor with the correct "forward" direction for autotiling.

**Why this priority**: Standardizing the modeling pipeline prevents recurring alignment issues and reduces trial-and-error during asset creation.

**Independent Test**: Create a simple "End Cap" mesh in Blender following the guidelines, export to .res, and import it; it should immediately face the correct direction when painted as an end cap.

**Acceptance Scenarios**:

1. **Given** the modeling guidelines, **When** a mesh is authored with "Forward" matching the documentation, **Then** the editor correctly identifies its orientation without manual correction.

---

## Clarifications

### Session 2026-02-10
- Q: Should the system support multiple orientation standards or enforce a single strict standard? → A: Strict Single Standard: Enforce one global coordinate standard for all new assets.
- Q: What should be the baseline "Forward" direction (Canonical 0°) for asymmetrical meshes (e.g. End Caps, T-Junctions)? → A: South-Heavy: Canonical 0° has the "open" side or "stem" facing South (+Z in Godot).
- Q: What should the system do if a connection pattern is required but no mesh is assigned to that slot? → A: magenta box fallback mesh

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The autotiler MUST detect neighbors on the same Y-plane (Layer 0) for bitmask calculation.
- **FR-002**: The system MUST enforce a single strict global coordinate standard (South-facing as 0 degrees) for all imported mesh variants to ensure cross-set consistency.
- **FR-003**: The editor MUST support "South-heavy" modeling conventions, ensuring T-junction stems and corner "insides" face the expected direction (South/Camera-facing) by default.
- **FR-004**: The system MUST compensate for any 180-degree or 90-degree offsets introduced by Blender's coordinate system (Z-up) relative to Godot's (Y-up, -Z forward).
- **FR-005**: The editor MUST provide visual feedback by rendering a magenta box fallback mesh if a required connection pattern cannot be satisfied by the assigned meshes.

### Modeling Guidelines & Orientation Diagrams

To ensure correct alignment, tiles must be modeled in Blender using the following coordinate standards:

**Standard Orientation (Top-Down View in Blender)**:
- **Forward (+Y in Blender)**: Should represent the "primary" connection direction for asymmetrical tiles (e.g., where the "stem" of a T-junction or the "opening" of an end-cap points). In this project, **Forward is South**.
- **Up (+Z in Blender)**: Becomes +Y in Godot.
- **Origin (0,0,0)**: Must be at the **bottom-center** of the 16m x 16m x 16m cell for correct ground-plane alignment.
- **Note**: The basic placeholder cube MUST be offset by +8m on the Y-axis to match this standard.

**Canonical Shape Rotations (Top-Down)**:
```text
North (-Z in Godot)
      ^
      |
West <+--- > East
      |
      v
South (+Z in Godot)
```

1. **End Cap (Canonical 0°)**: Opening should face **South** (towards the camera).
2. **Corner (Canonical 0°)**: Outer Corner should connect **South** and **West**.
3. **T-Junction (Canonical 0°)**: The "flat" side should be on the **North**, with the "stem" pointing **South**.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% of the 15 canonical shapes align perfectly at their seams when painted in any valid configuration.
- **SC-002**: A 3D artist can author a new tile set from scratch in Blender and have it function correctly in the editor in under 10 minutes of setup.
- **SC-003**: No "magenta" error boxes appear for any of the 47 standard rotated bitmask patterns when a full 16-mesh set is assigned.

## Assumptions

- The editor uses a 16m grid as per current refinements.
- Blender is used with standard Z-up export settings.
- The user is modeling "South-heavy" assets where the primary detail or "opening" often faces the camera/downward by default.