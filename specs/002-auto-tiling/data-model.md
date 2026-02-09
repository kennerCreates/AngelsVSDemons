# Data Model: Auto-Tiling for Grid Map

**Branch**: `002-auto-tiling` | **Date**: 2026-02-09

## Entities

### TileSet

A named collection of tile variant meshes mapped to blob auto-tile configurations.

| Field | Type | Description |
|-------|------|-------------|
| name | String | Unique identifier for the tile set (e.g., "cliff", "building") |
| source_glb | String | Filename of the source .glb file in `assets/tile_sets/` |
| assignments | Dictionary[int, String] | Maps canonical bitmask → mesh name from the .glb file |
| mesh_library_offset | int | Starting item ID in the shared MeshLibrary for this set's meshes |

**Identity**: Unique by `name`. No two tile sets may share the same name.

**Lifecycle**:
- Created: When designer imports a .glb and completes the visual assignment UI
- Modified: When designer re-imports to update variant meshes
- Referenced: By map cells via the `tile_set` field
- The built-in "basic_cube" tile set always exists and cannot be removed

### TileVariant

A single mesh shape that covers one or more blob configurations via rotation.

| Field | Type | Description |
|-------|------|-------------|
| mesh_name | String | Name of the MeshInstance3D from the .glb scene |
| mesh | Mesh | The extracted Mesh resource |
| canonical_bitmask | int | The base bitmask this variant is authored for |
| covered_bitmasks | Array[int] | All bitmasks this variant covers (via rotation) |
| item_id | int | Assigned MeshLibrary item ID |

**Relationships**: A TileSet contains up to 15 TileVariants. Each TileVariant covers 1–4 bitmask configurations (via Y-axis rotation). Together, a complete tile set's variants cover all 47 blob configurations.

### BitmaskEntry

A lookup table entry mapping a specific bitmask to a MeshLibrary item and rotation.

| Field | Type | Description |
|-------|------|-------------|
| bitmask | int | The 8-bit blob bitmask value (0–255, 47 valid values) |
| item_id | int | MeshLibrary item ID for the mesh to display |
| orientation | int | GridMap orientation index (0–3 for Y-axis rotations) |

**Note**: This is not persisted — it's computed at runtime from the TileSet's assignments. The lookup table is a `Dictionary[int, Array]` keyed by bitmask, valued as `[item_id, orientation]`.

### Map (V2)

Extended from V1 to include tile set identity per cell.

| Field | Type | Description |
|-------|------|-------------|
| version | int | Save format version (2) |
| cell_size | Vector3 | Dimensions of each grid cell (default 1,1,1) |
| tile_sets | Array[String] | Names of all tile sets used in this map |
| cells | Cell[] | All occupied cells with tile set assignments |

**Lifecycle**: Same as V1 — created on editor open, modified by paint/erase, serialized to JSON.

### Cell (V2)

A single occupied position with tile set identity.

| Field | Type | Description |
|-------|------|-------------|
| position | Vector3i | Grid coordinates (x, y, z) |
| tile_set | String | Name of the tile set this cell belongs to |

**Key change from V1**: Cells no longer store `item` or `orientation`. These are derived from the blob bitmask at load time (FR-013). The authoritative data per cell is position + tile set identity only.

**State transitions**:
- Empty → Occupied: Left-click paint sets `tile_set` to the active tile set
- Occupied → Empty: Right-click erase removes the cell entirely
- Occupied → Different set: Paint over with a different active tile set replaces the `tile_set` value

### Map File V2 (JSON)

```json
{
  "version": 2,
  "cell_size": { "x": 1.0, "y": 1.0, "z": 1.0 },
  "tile_sets": ["basic_cube", "cliff"],
  "cells": [
    { "x": 0, "y": 0, "z": 0, "tile_set": "cliff" },
    { "x": 1, "y": 0, "z": 0, "tile_set": "cliff" },
    { "x": 5, "y": 0, "z": 3, "tile_set": "basic_cube" }
  ]
}
```

**Validation rules**:
- `version` must be 1 or 2 (1 triggers migration)
- `cell_size` values must be positive floats
- Each cell must have integer `x`, `y`, `z` coordinates and a valid `tile_set` string
- All `tile_set` values in cells must be listed in the `tile_sets` array
- All tile sets referenced must have a matching definition file in `assets/tile_sets/`
- Duplicate positions are rejected (last-write-wins if encountered)

### TileSet Definition File (JSON)

```json
{
  "name": "cliff",
  "source_glb": "cliff_tiles.glb",
  "assignments": {
    "0": "cliff_isolated",
    "2": "cliff_end_cap",
    "24": "cliff_straight",
    "10": "cliff_outer_corner",
    "11": "cliff_inner_corner"
  }
}
```

**Validation rules**:
- `name` must be non-empty and unique across all tile set definitions
- `source_glb` must reference an existing file in `assets/tile_sets/`
- `assignments` keys must be valid canonical bitmask values (string representation of int)
- `assignments` values must match mesh names found in the referenced .glb scene

### MeshLibrary Items

The shared MeshLibrary accommodates all loaded tile sets. Each tile set gets a contiguous block of item IDs.

| Range | Tile Set | Description |
|-------|----------|-------------|
| 0 | (reserved) | Error placeholder mesh (magenta box) |
| 1–15 | basic_cube | Built-in cube tile set (1 mesh for all configs) |
| 16–30 | (first imported set) | Up to 15 meshes per tile set |
| 31–45 | (second imported set) | Up to 15 meshes per tile set |
| ... | ... | Contiguous blocks of 15 |

## Relationships

```
TileSet 1──* TileVariant           (a tile set contains up to 15 variants)
TileSet 1──* BitmaskEntry          (47 lookup entries per tile set, computed)
Map 1──* Cell                      (a map contains zero or more cells)
Cell *──1 TileSet                  (each cell references one tile set by name)
TileSet 1──1 TileSet Definition    (persisted as JSON in assets/tile_sets/)
Map 1──1 Map File                  (persisted as JSON in maps/)
```

## GridMap Mapping

| Data Model | GridMap API |
|------------|-------------|
| All cells | `grid_map.get_used_cells()` |
| Cell tile set | Tracked externally in `TileSetManager._cell_sets: Dictionary[Vector3i, String]` |
| Cell bitmask → item + rotation | `grid_map.set_cell_item(pos, item_id, orientation)` |
| Erase cell | `grid_map.set_cell_item(pos, GridMap.INVALID_CELL_ITEM)` |
| Clear all | `grid_map.clear()` + `_cell_sets.clear()` |

**Key architecture note**: GridMap only knows about MeshLibrary item IDs and orientations. Tile set identity is tracked externally by `TileSetManager` in a `Dictionary[Vector3i, String]` mapping position → tile set name. This avoids fighting GridMap's data model while maintaining the information needed for auto-tiling and serialization.
