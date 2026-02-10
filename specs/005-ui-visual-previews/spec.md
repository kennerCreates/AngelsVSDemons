# Feature Specification: UI Visual Previews for Tile Set Importer

**Feature Branch**: `005-ui-visual-previews`  
**Created**: 2026-02-10  
**Status**: Draft  
**Input**: User description: "add ascii art diagrams to the tile set importer ui menu where up is Y forward in blender and right is X forward. add preview photos of the Array Meshes to same menu."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Visual Orientation Guidance (Priority: P1)

As an artist importing a tile set, I want to see a diagram of the connection pattern for each slot so that I can correctly assign meshes without trial and error in the editor.

**Why this priority**: The assignment process is currently blind, relying only on text labels. Visual diagrams drastically reduce the cognitive load and prevent incorrect rotations.

**Independent Test**: Open the Tile Assignment Dialog and verify that each configuration slot (Isolated, End Cap, Corner, etc.) displays a corresponding ASCII art diagram representing its connection points.

**Acceptance Scenarios**:

1. **Given** the Tile Assignment Dialog is open, **When** viewing any assignment slot, **Then** an ASCII diagram is visible showing the connectivity pattern.
2. **Given** the ASCII diagrams, **When** interpreted using the Blender orientation (Y-Forward = Up, X-Forward = Right), **Then** they accurately match the physical connection logic of the meshes.

---

### User Story 2 - Mesh Thumbnail Previews (Priority: P2)

As an artist, I want to see a visual preview of the meshes I am assigning so that I can quickly identify which variant (e.g., "Stone_Wall_Corner") corresponds to which slot.

**Why this priority**: Mesh filenames can be ambiguous or long. A visual thumbnail provides immediate confirmation of the mesh's geometry.

**Independent Test**: Import a folder of .res files and verify that each mesh in the "Imported Meshes" list displays a 3D thumbnail or "preview photo".

**Acceptance Scenarios**:

1. **Given** a list of imported meshes, **When** selecting a mesh, **Then** a clear visual preview of its geometry is displayed.
2. **Given** the preview area, **When** switching between different meshes, **Then** the preview updates instantly to reflect the newly selected geometry.

---

## Edge Cases

- **Missing Meshes**: How does the system display a preview if a mesh is corrupted or fails to load? (Fallback to a placeholder "No Preview" image).
- **Large Tile Sets**: If 50+ meshes are imported, does the UI handle scrolling while maintaining preview performance?
- **Small Windows**: Does the ASCII art remain readable on smaller monitor resolutions?

## Clarifications

### Session 2026-02-10
- Q: How should mesh previews be handled technically? → A: Generated Textures: System renders each mesh once to a Texture2D and caches it in-memory for the duration of the editor session.
- Q: How should ASCII art diagrams be rendered to ensure they remain aligned? → A: Monospace Font: Use a code-style font (e.g., JetBrains Mono) for diagrams.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The system MUST display an ASCII art diagram using a Monospace font for each of the 15 canonical tile configurations in the assignment menu.
- **FR-002**: ASCII diagrams MUST be oriented such that the "Up" direction on the screen represents **+Y Forward** in Blender and the "Right" direction represents **+X Forward** in Blender.
- **FR-003**: The system MUST render each imported `ArrayMesh` once to a Texture2D thumbnail and cache it for display.
- **FR-004**: The preview MUST be rendered from an angle that clearly shows the mesh's connectivity points (e.g., 3/4 perspective).
- **FR-005**: The UI MUST update the preview dynamically when the user selects a mesh from the import list.

### Key Entities *(include if feature involves data)*

- **Assignment Slot**: Represents a specific autotiling bitmask configuration (e.g., Corner, T-Junction).
- **Mesh Preview**: A generated image or viewport render of a specific `ArrayMesh`.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% of canonical assignment slots have a corresponding ASCII art diagram.
- **SC-002**: User assignment error rate is less than 5% during first-time configuration of a new tile set.
- **SC-003**: Mesh previews load in under 100ms when selecting an item in the list.
- **SC-004**: The UI layout remains functional and readable at the project's minimum supported resolution (e.g., 1280x720).