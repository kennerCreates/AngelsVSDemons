# Research: Auto-Tiling for Grid Map

**Branch**: `002-auto-tiling` | **Date**: 2026-02-09

## R-001: Blender-to-Godot Mesh Import Pipeline

**Decision**: Export tile variant meshes from Blender as `.glb` files, then build the MeshLibrary programmatically in GDScript using the existing `MeshLibraryBuilder` pattern.

**Rationale**: The existing `MeshLibraryBuilder` class already creates a MeshLibrary at runtime with a `BoxMesh`. Extending it to load `.glb` files is a natural evolution. `.glb` files are self-contained binary assets that don't require Blender to be installed. Godot's `GLTFDocument.append_from_file()` + `GLTFState` can load `.glb` scenes at runtime. The meshes are extracted by walking the scene tree for `MeshInstance3D` children.

**Alternatives considered**:
- **Direct `.blend` import** (Godot's built-in Blender importer): Auto-reimports when `.blend` changes, but requires Blender installed on every dev machine. Editor-time only.
- **Scene-to-MeshLibrary** (Godot menu: Scene > Export As > MeshLibrary): Official workflow but manual re-export on every mesh change. Tedious for iterative Blender workflow.
- **Naming convention / manifest file**: Rejected in favor of visual assignment UI per spec clarification.

**Import workflow**:
1. Designer exports tile variants from Blender as a single `.glb` (or one per variant)
2. In-editor: designer clicks "Import Tile Set" → file dialog opens
3. Script loads the `.glb` via `PackedScene.load()` or `GLTFDocument`
4. Walks scene tree, extracts each `MeshInstance3D.mesh`
5. Presents meshes in the visual assignment dialog
6. Designer drag-and-drops meshes onto configuration slots
7. Script builds MeshLibrary items with deterministic IDs

**Key API**:
```gdscript
# Loading a .glb as a scene
var scene: PackedScene = load("res://assets/tile_sets/cliff.glb")
var root: Node3D = scene.instantiate()
for child in root.get_children():
    if child is MeshInstance3D:
        var mesh: Mesh = child.mesh
        # Add to MeshLibrary...
root.queue_free()

# MeshLibrary API
library.create_item(id)
library.set_item_mesh(id, mesh)
library.set_item_name(id, name)
library.set_item_shapes(id, [shape, Transform3D.IDENTITY])  # collision
```

## R-002: GridMap Orientation System for Y-Axis Rotations

**Decision**: Use GridMap orientation indices 0, 1, 2, 3 for the four Y-axis rotations (0°, 90°, 180°, 270°).

**Rationale**: GridMap supports 24 orthogonal orientations (all possible 90° rotations in 3D). The first four indices correspond to pure Y-axis rotations, which is all auto-tiling needs (tiles are only rotated around the vertical axis).

**Orientation mapping**:

| Rotation | Orientation Index | Basis |
|----------|------------------|-------|
| 0° (identity) | 0 | `Basis(1, 0, 0, 0, 1, 0, 0, 0, 1)` |
| 90° CCW | 1 | `Basis(0, -1, 0, 1, 0, 0, 0, 0, 1)` |
| 180° | 2 | `Basis(-1, 0, 0, 0, -1, 0, 0, 0, 1)` |
| 270° CCW | 3 | `Basis(0, 1, 0, -1, 0, 0, 0, 0, 1)` |

**Programmatic calculation** (for verification):
```gdscript
const Y_ROT_0: int = 0
const Y_ROT_90: int = 1
const Y_ROT_180: int = 2
const Y_ROT_270: int = 3

# To verify at runtime:
# var basis := Basis.from_euler(Vector3(0, deg_to_rad(90), 0))
# var index := basis.get_orthogonal_index()  # returns 1
```

**Key methods**:
- `GridMap.set_cell_item(pos, item_id, orientation)` — places tile with rotation
- `GridMap.get_cell_item_orientation(pos)` — reads back the orientation
- `GridMap.get_basis_with_orthogonal_index(index)` — converts index to Basis
- `GridMap.get_orthogonal_index_from_basis(basis)` — converts Basis to index

## R-003: Blob Auto-Tile Bitmask System (47 Configurations)

**Decision**: Use the standard blob auto-tile algorithm with an 8-bit bitmask encoding. Diagonals only count when both adjacent cardinals are present, yielding 47 valid configurations.

**Rationale**: The blob/47-tile system is the industry standard for seamless auto-tiling. It's well-documented, proven in production games, and provides the right balance between visual quality (smooth inner/outer corners) and authoring effort (~15 unique meshes).

**Bitmask encoding** (bit positions):

| Direction | Bit | Value |
|-----------|-----|-------|
| NW | 0 | 1 |
| N | 1 | 2 |
| NE | 2 | 4 |
| W | 3 | 8 |
| E | 4 | 16 |
| SW | 5 | 32 |
| S | 6 | 64 |
| SE | 7 | 128 |

**Blob rule**: A diagonal bit is only set if both adjacent cardinal bits are also set:
- NW (1) requires N (2) AND W (8)
- NE (4) requires N (2) AND E (16)
- SW (32) requires S (64) AND W (8)
- SE (128) requires S (64) AND E (16)

**Bitmask calculation in GDScript**:
```gdscript
func compute_bitmask(cell: Vector3i) -> int:
    var mask: int = 0
    var n: bool = _has_same_set(cell + Vector3i(0, 0, -1))
    var s: bool = _has_same_set(cell + Vector3i(0, 0, 1))
    var e: bool = _has_same_set(cell + Vector3i(1, 0, 0))
    var w: bool = _has_same_set(cell + Vector3i(-1, 0, 0))

    if n: mask |= 2
    if e: mask |= 16
    if s: mask |= 64
    if w: mask |= 8
    if n and w and _has_same_set(cell + Vector3i(-1, 0, -1)): mask |= 1
    if n and e and _has_same_set(cell + Vector3i(1, 0, -1)): mask |= 4
    if s and w and _has_same_set(cell + Vector3i(-1, 0, 1)): mask |= 32
    if s and e and _has_same_set(cell + Vector3i(1, 0, 1)): mask |= 128
    return mask
```

**15 unique mesh shapes** (with Y-rotation equivalences):

| Shape | Description | Configs | Rotations |
|-------|-------------|---------|-----------|
| 1. Isolated | No neighbors | 1 | 0° only |
| 2. End cap | 1 cardinal neighbor | 4 | 0°, 90°, 180°, 270° |
| 3. Straight | 2 opposite cardinals | 2 | 0°, 90° |
| 4. Outer corner | 2 adjacent cardinals, no diagonal | 4 | 0°, 90°, 180°, 270° |
| 5. Inner corner | 2 adjacent cardinals + diagonal | 4 | 0°, 90°, 180°, 270° |
| 6. T-junction bare | 3 cardinals, 0 diagonals | 4 | 0°, 90°, 180°, 270° |
| 7. T-junction 1 corner (left) | 3 cardinals, 1 diagonal (left side) | 4 | 0°, 90°, 180°, 270° |
| 8. T-junction 1 corner (right) | 3 cardinals, 1 diagonal (right side) | 4 | 0°, 90°, 180°, 270° |
| 9. T-junction 2 corners | 3 cardinals, 2 diagonals | 4 | 0°, 90°, 180°, 270° |
| 10. Cross bare | 4 cardinals, 0 diagonals | 1 | 0° only |
| 11. Cross 1 corner | 4 cardinals, 1 diagonal | 4 | 0°, 90°, 180°, 270° |
| 12. Cross 2 adjacent corners | 4 cardinals, 2 adjacent diagonals | 4 | 0°, 90°, 180°, 270° |
| 13. Cross 2 opposite corners | 4 cardinals, 2 opposite diagonals | 2 | 0°, 90° |
| 14. Cross 3 corners | 4 cardinals, 3 diagonals | 4 | 0°, 90°, 180°, 270° |
| 15. Full | 4 cardinals, 4 diagonals | 1 | 0° only |

**Total**: 1 + 4 + 2 + 4 + 4 + 4 + 4 + 4 + 4 + 1 + 4 + 4 + 2 + 4 + 1 = **47 configurations** ✓

**Note**: Shapes 7 and 8 (T-junction with 1 corner on left vs right) are mirror images that cannot be achieved by Y-rotation alone. They require separate meshes. If the designer creates meshes with bilateral symmetry, these could visually merge, but the system must treat them as distinct to ensure correct auto-tiling.

**Known risks**:
- The spec states ~13 unique meshes, but precise analysis shows 15. The discrepancy is because 2 mirror-pair shapes (T-junction 1 corner left/right) were initially counted as one. Updated SC-007 should reflect 15.
- The complete bitmask-to-(mesh_id, rotation) lookup table must be generated and validated before implementation. This table has 47 entries.

## R-004: Map Save Format V2 with Tile Set Identity

**Decision**: Extend the v1 JSON format with a `tile_sets` array and a `tile_set` field per cell. Bump version to 2. Auto-migrate v1 files on load by assigning all cells to the built-in "basic_cube" tile set.

**Rationale**: The existing v1 format stores `{x, y, z, item, orientation}` per cell. V2 adds a `tile_set` string field per cell to identify which tile set the cell belongs to. The `item` field becomes the MeshLibrary item ID within that tile set (recalculated from the bitmask on load). The `orientation` field stores the GridMap orientation index.

**V2 format**:
```json
{
  "version": 2,
  "cell_size": { "x": 1.0, "y": 1.0, "z": 1.0 },
  "tile_sets": ["basic_cube", "cliff", "building"],
  "cells": [
    { "x": 0, "y": 0, "z": 0, "tile_set": "cliff" },
    { "x": 1, "y": 0, "z": 0, "tile_set": "cliff" },
    { "x": 5, "y": 0, "z": 3, "tile_set": "building" }
  ]
}
```

**Key change**: Cells no longer store `item` or `orientation`. These are derived from the bitmask on load (FR-013). The save file only needs to store which tile set each cell belongs to. This avoids stale item/orientation data and ensures the auto-tile calculation is always authoritative.

**Migration from v1**:
```gdscript
if version == 1:
    # All v1 cells used item_id=0 (land cube)
    # Assign all to "basic_cube" tile set
    for cell in cells:
        cell["tile_set"] = "basic_cube"
    version = 2
```

## R-005: Error Placeholder Mesh

**Decision**: Use a bright magenta `BoxMesh` (0.8 scale) with an unlit `StandardMaterial3D` as the error placeholder for missing tile variants.

**Rationale**: Magenta is the traditional "missing texture" color in game engines. A slightly undersized box (0.8 × 0.8 × 0.8) prevents z-fighting with neighboring tiles while remaining unmistakable. An unlit material ensures it's visible regardless of lighting conditions.

**Implementation**:
```gdscript
static func create_error_placeholder() -> Mesh:
    var box: BoxMesh = BoxMesh.new()
    box.size = Vector3(0.8, 0.8, 0.8)
    var mat: StandardMaterial3D = StandardMaterial3D.new()
    mat.albedo_color = Color.MAGENTA
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    box.material = mat
    return box
```

## R-006: Tile Set Persistence Format

**Decision**: Save tile set definitions as JSON files in `assets/tile_sets/`. Each file maps mesh names to configuration slots, alongside a reference to the `.glb` source file.

**Rationale**: JSON is consistent with the existing map save format. Storing the tile set definition separately from the map allows tile sets to be shared across maps and re-imported without affecting map data.

**Tile set definition format**:
```json
{
  "name": "cliff",
  "source_glb": "cliff_tiles.glb",
  "assignments": {
    "0": "isolated_mesh_name",
    "2": "end_cap_mesh_name",
    "24": "straight_mesh_name"
  }
}
```

The keys are the canonical bitmask values (as strings). The values are mesh names from the `.glb` file. Rotational variants are not stored — they share the canonical mesh and the system calculates the rotation.
