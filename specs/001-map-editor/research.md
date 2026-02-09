# Research: Map Editor — Tile Drawing

**Branch**: `001-map-editor` | **Date**: 2026-02-08

## R-001: Mouse-to-Grid Coordinate Mapping

**Decision**: Use Plane intersection (ray vs y=0 plane), not physics raycasting.

**Rationale**: The map editor operates on a flat grid (single y-layer). `Plane.intersects_ray()` with `Camera3D.project_ray_origin/normal` converts screen position to world position without requiring collision shapes, physics frames, or `PhysicsDirectSpaceState3D`. The result is passed through `GridMap.to_local()` then `GridMap.local_to_map()` to get the cell coordinate.

**Alternatives considered**:
- Physics raycast (`PhysicsRayQueryParameters3D`): Requires collision shapes on every MeshLibrary item, must run in `_physics_process`, adds complexity. Reserved for future gameplay where height variation or physics collision is needed.

## R-002: Click-and-Drag Painting Pattern

**Decision**: Track mouse button state (`_painting` / `_erasing` booleans) in `_unhandled_input`, paint on `InputEventMouseButton` press and on `InputEventMouseMotion` while held. Deduplicate with a `_last_painted_cell` guard.

**Rationale**: `_unhandled_input` ensures UI elements (save/load buttons) consume their events first, preventing paint-through-UI bugs. The `_last_painted_cell` check avoids redundant `set_cell_item` calls during drag (many motion events per frame for the same cell).

**Alternatives considered**:
- `_input`: Would require manual `accept_event()` coordination with UI layer.
- `_process` with `Input.is_mouse_button_pressed()`: Loses per-event position granularity, can miss cells during fast drags.

## R-003: Map Save/Load Format

**Decision**: Custom JSON format with a version field, cell_size metadata, and an array of cell records `{x, y, z, item, orientation}`.

**Rationale**: JSON is human-readable (easy debugging), VCS-friendly (meaningful diffs), engine-version-independent, and easy to validate on load. `GridMap.get_used_cells()` returns all occupied positions; `get_cell_item()` and `get_cell_item_orientation()` provide the data per cell. On load, `GridMap.clear()` then iterate `set_cell_item()`.

**Alternatives considered**:
- Godot `.tres` resource: Couples format to Godot internals, harder to diff, fragile across engine versions.
- Binary/packed format: Better compression for huge maps, but premature for 256×256 scope and loses debuggability.
- PackedScene (`.tscn`): Preserves everything natively but is opaque and not designed for custom data exchange.

## R-004: GridMap + MeshLibrary Setup

**Decision**: Create MeshLibrary programmatically at runtime with a single `BoxMesh` item for land tiles. GridMap `cell_size = Vector3(1, 1, 1)` with `cell_center_x = false`, `cell_center_z = false` for corner-aligned placement.

**Rationale**: A BoxMesh provides a solid 3D block that reads clearly as a land tile against empty void — visually distinct and consistent with the grid-based voxel aesthetic common in RTS editors. Corner-alignment simplifies the coordinate math — cell `(0, 0, 0)` occupies world space `(0, 0, 0)` to `(1, 0, 1)`. The MeshLibrary can later be promoted to a `.tres` resource when more tile types are added.

**Alternatives considered**:
- PlaneMesh: Thinner visual profile, harder to distinguish from empty space at certain camera angles, no visible side faces.
- Editor-created `.tres` MeshLibrary: Better for multiple tile types, but adds manual asset management overhead for a single-tile MVP.

## R-005: Camera Rig for Near-Isometric Perspective

**Decision**: Three-node hierarchy: `CameraPivot (Node3D)` → `CameraArm (Node3D)` → `Camera3D`. Pivot moves on XZ for panning. Arm is pitched at ~35° for near-isometric angle. Camera z-offset controls zoom distance. WASD/arrows for pan, mouse wheel for zoom.

**Rationale**: Separating pan (pivot), angle (arm), and zoom (camera offset) into distinct nodes makes each concern independently adjustable. The ~35° pitch gives a natural isometric feel with perspective foreshortening. Perspective camera (not orthographic) per user requirement.

**Alternatives considered**:
- Single Camera3D with transform math: Works but mixes pan/zoom/rotation in one transform, harder to maintain.
- SpringArm3D: Designed for follow-cameras with collision, unnecessary for a fixed-angle editor camera.

## R-006: Performance at 256×256 Scale

**Decision**: GridMap handles 65,536 cells on a single y-layer without concern. Default `cell_octant_size = 8` is adequate.

**Rationale**: GridMap groups cells into octants (8×8×8 = 512 cells each). A 256×256 flat grid produces ~1,024 octants, of which only ~25 are visible at typical RTS zoom. Jolt Physics handles 65K static collision shapes efficiently. Key constraint: keep all tiles using a single shared material (texture atlas) to maintain 1 draw call per visible octant.

**Known risks**:
- GridMap cell placement must happen on the main thread (threading bug: godotengine/godot#63106).
- Modifying a cell rebuilds its entire octant — avoid bulk edits of hundreds of cells per frame during gameplay (not an issue for editor use).
- Material variety multiplies draw calls per octant — mitigate with texture atlas.
