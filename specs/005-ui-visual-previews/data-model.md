# Data Model: UI Visual Previews

## UI Entities

### AssignmentSlot Visuals
Extends the existing `AssignmentSlot` concept with UI-specific metadata.

| Field | Type | Description |
|-------|------|-------------|
| bitmask | int | Canonical bitmask (ID) |
| label | String | Human-readable name (e.g., "End Cap (S)") |
| diagram | String | Multiline ASCII art representing connection points |

### MeshPreview
Metadata for the generated thumbnails.

| Field | Type | Description |
|-------|------|-------------|
| mesh_name | String | Filename of the ArrayMesh |
| thumbnail | Texture2D | Generated static image |
| is_generated | bool | State tracking for the caching system |

## ASCII Diagram Logic (Blender-to-UI)

Diagrams are 3x3 grids representing connections.

```text
[Y+]  [N]
  \   /
   [O]
  /   
[Y-]  [S]
```

Example (Corner South-West):
```text
· · ·
■ O ·
· ■ ·
```
*(Center 'O' is the tile, '■' are connection points, '·' are empty)*
