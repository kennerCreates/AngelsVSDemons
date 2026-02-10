# Data Model: Editor Tile Refinements

**Feature**: 003-editor-tile-refinements
**Date**: 2026-02-10

This document describes data model changes relative to the 002-auto-tiling baseline.

## Entity Changes

### TileSetResource (modified)

| Field | Old | New | Notes |
|-------|-----|-----|-------|
| `source_glb: String` | `.glb` filename | **Removed** | Replaced by `source_folder` |
| `source_folder: String` | — | Subfolder name | e.g., `"TileSet_0_Basic"` |

All other fields unchanged: `tile_set_name`, `assignments`, `meshes`, `item_id_offset`, `lookup_table`.

### TileSet Definition File (modified JSON format)

**Old format** (002-auto-tiling):
```json
{
  "name": "terrainset_1",
  "source_glb": "terrainset_1.glb",
  "assignments": {
    "0": "isolated",
    "2": "end_cap"
  }
}
```

**New format** (003-editor-tile-refinements):
```json
{
  "name": "TileSet_0_Basic",
  "source_folder": "TileSet_0_Basic",
  "assignments": {
    "0": "terrainset_1_Plane",
    "2": "terrainset_1_Plane_001"
  }
}
```

Key change: `"source_glb"` → `"source_folder"`. The folder is relative to `assets/tile_sets/`.

### GridMap Configuration (modified)

| Property | Old | New |
|----------|-----|-----|
| `cell_size` | `Vector3(1, 1, 1)` | `Vector3(16, 16, 16)` |
| `cell_center_y` | `true` (default) | `false` |

`cell_center_x` and `cell_center_z` remain `false` (unchanged).

### Map Save Format (unchanged)

The V2 JSON map format stores grid indices (`x`, `y`, `z` as integers), not world coordinates. Saved maps remain valid at the new cell size — only the visual scale changes when loaded. No version bump needed.

## Mesh Source Convention

### Old (.glb pipeline)
```
assets/tile_sets/
├── terrainset_1.glb          # Single .glb file containing all meshes
└── terrainset_1.json         # Definition file referencing .glb
```

### New (.res pipeline)
```
assets/tile_sets/
├── TileSet_0_Basic/          # Folder per tile set
│   ├── terrainset_1_Plane.res
│   ├── terrainset_1_Plane_001.res
│   ├── terrainset_1_Plane_002.res
│   └── ...                   # One .res ArrayMesh per variant
└── TileSet_0_Basic.json      # Definition file referencing folder
```

### Mesh Naming
- Each `.res` file's name (without extension) becomes the mesh name in `TileSetResource.meshes`.
- Example: `terrainset_1_Plane_001.res` → mesh name `terrainset_1_Plane_001`.

## MeshLibrary Item Allocation (unchanged)

The item ID allocation scheme from 002-auto-tiling is unchanged:

| ID Range | Tile Set |
|----------|----------|
| 0 | Error placeholder (magenta box, now 12.8m) |
| 1–15 | basic_cube |
| 16–30 | First imported tile set |
| 31–45 | Second imported tile set |
| ... | Contiguous blocks of 15 per set |
