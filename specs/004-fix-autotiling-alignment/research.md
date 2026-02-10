# Research: Autotiling Mesh Alignment

**Feature**: 004-fix-autotiling-alignment
**Date**: 2026-02-10

## R-001: Godot 4 GridMap Orientation Indices

**Decision**: Use indices `0, 22, 10, 16` for Y-axis rotations.

**Rationale**: In Godot 4, the `GridMap` orientation is an integer (0-23) representing the combination of orthogonal rotations. For pure Y-axis rotations (no flipping or X/Z tilting), the mapping is:
- **0° (Identity)**: `0`
- **90° CW**: `22`
- **180° CW**: `10`
- **270° CW**: `16`

Previous versions of the code used `0, 3, 2, 1`, which were either for an older Godot version or a different rotation convention, causing meshes to tilt onto their sides and break alignment.

## R-002: South-Heavy Modeling Standard

**Decision**: Adopt a "South-Heavy" baseline for all mesh variants.

**Rationale**: Most top-down or 3/4 perspective assets are authored with their primary detail or "opening" facing the camera (South/+Z). By aligning the autotiling logic to this convention:
1.  Artists can model in Blender with the "opening" facing `-Y` (Blender) / `+Z` (Godot) by default.
2.  The `CANONICAL_BITMASKS` in `AutoTiler.gd` now represent patterns that connect towards the South (bit 64) for asymmetric shapes (End Cap, T-Junction).

**Revised Canonical Mapping**:
| Shape | Base Bitmask (South-Heavy) | Description |
|-------|----------------------------|-------------|
| End Cap | 64 | Connector points South |
| Corner | 72 | Connects South + West |
| T-Junction | 88 | Connects East + West + South (stem points South) |

## R-003: Plane Epsilon for Y-Centering Fix

**Decision**: Set the raycast `_ground_plane` height to `0.01` in `tile_painter.gd`.

**Rationale**: With `cell_center_y = false`, the GridMap cells at layer 0 occupy the range `[0.0, 16.0)` in world Y-space. A raycast hitting exactly `0.0` can be rounded down to `-1` by the `local_to_map()` logic due to floating-point imprecision. Raising the intersection plane by a tiny epsilon ensures the world-to-map conversion consistently lands in cell index `0`.

## R-004: Blender-to-Godot Coordinate Mapping

**Decision**: Standardize modeling orientation in Blender.

**Rationale**:
- **Blender +Y (Forward)**: Becomes **Godot -Z (North)**.
- **Blender -Y (Back)**: Becomes **Godot +Z (South)**.
- **Blender +Z (Up)**: Becomes **Godot +Y (Up)**.

To match the "South-Heavy" logic, assets should be modeled "facing" the Blender `-Y` axis (towards the artist) so they import as "South-facing" (facing the camera) at 0° rotation.
