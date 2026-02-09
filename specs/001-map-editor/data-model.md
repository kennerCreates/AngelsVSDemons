# Data Model: Map Editor — Tile Drawing

**Branch**: `001-map-editor` | **Date**: 2026-02-08

## Entities

### Map

The top-level container representing the game world layout being edited.

| Field       | Type      | Description                                  |
|-------------|-----------|----------------------------------------------|
| version     | int       | Save format version (currently 1)            |
| cell_size   | Vector3   | Dimensions of each grid cell (default 1,1,1) |
| cells       | Cell[]    | All occupied cells in the map                |

**Lifecycle**: Created empty when the editor opens. Modified by paint/erase operations. Serialized to a Map File on save. Replaced wholesale on load.

### Cell

A single occupied position in the grid.

| Field       | Type     | Description                                       |
|-------------|----------|---------------------------------------------------|
| position    | Vector3i | Grid coordinates (x, y, z). y=0 for flat maps.   |
| item        | int      | MeshLibrary item ID (0 = land)                    |
| orientation | int      | Rotation index (0 = default, no rotation for MVP) |

**Identity**: Unique by `position`. No two cells share the same coordinates.

**State transitions**:
- Empty → Occupied: Left-click paint sets `item = 0` (land)
- Occupied → Empty: Right-click erase calls `set_cell_item(pos, INVALID_CELL_ITEM)`

### Map File (JSON)

Persisted representation on disk.

```json
{
  "version": 1,
  "cell_size": { "x": 1.0, "y": 1.0, "z": 1.0 },
  "cells": [
    { "x": 0, "y": 0, "z": 0, "item": 0, "orientation": 0 },
    { "x": 1, "y": 0, "z": 0, "item": 0, "orientation": 0 }
  ]
}
```

**Validation rules**:
- `version` must be a positive integer the editor recognizes
- `cell_size` values must be positive floats
- Each cell must have integer `x`, `y`, `z` coordinates and a valid `item` ID
- Duplicate positions are rejected (last-write-wins if encountered)

### MeshLibrary Items

| Item ID | Name | Mesh     | Description                    |
|---------|------|----------|--------------------------------|
| 0       | land | BoxMesh  | Solid block representing land  |

Future terrain types would receive sequential IDs (1 = water, 2 = rock, etc.) but are out of scope for this iteration.

## Relationships

```
Map 1──* Cell       (a map contains zero or more cells)
Cell *──1 Item      (each cell references one MeshLibrary item by ID)
Map 1──1 Map File   (a map serializes to/from one JSON file)
```

## GridMap Mapping

The data model maps directly to Godot's GridMap API:

| Data Model       | GridMap API                              |
|-------------------|------------------------------------------|
| All cells         | `grid_map.get_used_cells()`              |
| Cell item ID      | `grid_map.get_cell_item(pos)`            |
| Cell orientation   | `grid_map.get_cell_item_orientation(pos)` |
| Paint cell        | `grid_map.set_cell_item(pos, item_id)`   |
| Erase cell        | `grid_map.set_cell_item(pos, -1)`        |
| Clear all         | `grid_map.clear()`                       |
