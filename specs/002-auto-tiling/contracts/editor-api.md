# Contracts: Auto-Tiling for Grid Map

**Branch**: `002-auto-tiling` | **Date**: 2026-02-09

This is a Godot application (not a web service), so contracts are defined as script interfaces and signal conventions rather than REST/GraphQL endpoints.

## Script Interfaces

### AutoTiler

Pure data utility for blob bitmask computation and variant lookup. No scene dependencies — can be tested without Godot scene tree (Constitution XII).

| Method | Signature | Description |
|--------|-----------|-------------|
| `compute_bitmask` | `(cell: Vector3i, cell_sets: Dictionary, tile_set_name: String) -> int` | Computes the 8-bit blob bitmask for a cell, checking cardinal + conditional diagonal neighbors. Only considers neighbors belonging to the same tile set. |
| `get_variant` | `(bitmask: int, lookup_table: Dictionary) -> Array` | Returns `[item_id: int, orientation: int]` for a bitmask value. Returns error placeholder if bitmask not found in table. |
| `build_lookup_table` | `(tile_set: TileSetResource) -> Dictionary` | Generates the 47-entry bitmask → [item_id, orientation] lookup table for a tile set, accounting for rotational equivalences. |
| `get_affected_neighbors` | `(cell: Vector3i) -> Array[Vector3i]` | Returns up to 8 neighbor positions that need bitmask recalculation when the given cell changes. |

| Constant | Type | Value | Description |
|----------|------|-------|-------------|
| `NEIGHBOR_OFFSETS` | Array[Vector3i] | 8 direction offsets | N, NE, E, SE, S, SW, W, NW |
| `BIT_N` | int | 2 | North bit |
| `BIT_NE` | int | 4 | Northeast bit |
| `BIT_E` | int | 16 | East bit |
| `BIT_SE` | int | 128 | Southeast bit |
| `BIT_S` | int | 64 | South bit |
| `BIT_SW` | int | 32 | Southwest bit |
| `BIT_W` | int | 8 | West bit |
| `BIT_NW` | int | 1 | Northwest bit |
| `Y_ROT_0` | int | 0 | GridMap orientation for 0° |
| `Y_ROT_90` | int | 1 | GridMap orientation for 90° CCW |
| `Y_ROT_180` | int | 2 | GridMap orientation for 180° |
| `Y_ROT_270` | int | 3 | GridMap orientation for 270° CCW |
| `ERROR_ITEM_ID` | int | 0 | MeshLibrary item ID for error placeholder |

### TileSetResource

Data class holding a tile set's configuration. Extends `RefCounted`.

| Property | Type | Description |
|----------|------|-------------|
| `tile_set_name` | String | Unique name of the tile set |
| `source_glb` | String | Filename of the source .glb in `assets/tile_sets/` |
| `assignments` | Dictionary[int, String] | Canonical bitmask → mesh name mapping |
| `meshes` | Dictionary[String, Mesh] | Mesh name → loaded Mesh resource |
| `item_id_offset` | int | Starting MeshLibrary item ID for this set's meshes |
| `lookup_table` | Dictionary[int, Array] | Bitmask → [item_id, orientation] (computed) |

| Method | Signature | Description |
|--------|-----------|-------------|
| `save_to_file` | `(dir_path: String) -> Error` | Serializes tile set definition to JSON |
| `load_from_file` | `(file_path: String) -> Error` | Loads tile set definition from JSON |
| `get_missing_bitmasks` | `() -> Array[int]` | Returns bitmask values with no assigned variant |
| `assign_mesh` | `(bitmask: int, mesh_name: String) -> void` | Maps a canonical bitmask to a mesh |
| `unassign_mesh` | `(bitmask: int) -> void` | Removes a mesh assignment |

| Signal | Signature | Emitted when |
|--------|-----------|-------------|
| `variant_assigned` | `(bitmask: int, mesh_name: String)` | A mesh was assigned to a config slot |
| `variant_unassigned` | `(bitmask: int)` | A mesh assignment was removed |

### TileSetManager

Manages loaded tile sets, the active selection, and the external cell-to-tile-set mapping.

| Property | Type | Description |
|----------|------|-------------|
| `tile_sets` | Dictionary[String, TileSetResource] | All loaded tile sets by name |
| `active_tile_set` | String | Name of the currently selected tile set |
| `cell_sets` | Dictionary[Vector3i, String] | Maps cell position → tile set name |

| Method | Signature | Description |
|--------|-----------|-------------|
| `init` | `(grid_map: GridMap) -> void` | Initializes with GridMap reference, registers built-in "basic_cube" set |
| `import_tile_set` | `(glb_path: String) -> TileSetResource` | Loads a .glb, extracts meshes, returns a new TileSetResource for assignment |
| `register_tile_set` | `(tile_set: TileSetResource) -> void` | Adds a completed tile set to the manager and rebuilds the MeshLibrary |
| `remove_tile_set` | `(name: String) -> void` | Removes a tile set (fails if cells still use it). **Deferred** — not required by any current user story; implement when tile set management UI is added. |
| `set_active` | `(name: String) -> void` | Changes the active tile set for painting |
| `get_active` | `() -> TileSetResource` | Returns the active tile set resource |
| `paint_cell` | `(cell: Vector3i) -> void` | Assigns active tile set to cell, recalculates bitmasks for cell + neighbors |
| `erase_cell` | `(cell: Vector3i) -> void` | Removes cell, recalculates neighbor bitmasks |
| `get_cell_tile_set` | `(cell: Vector3i) -> String` | Returns which tile set a cell belongs to (empty string if unoccupied) |
| `recalculate_all` | `() -> void` | Recalculates bitmasks for all cells (used on map load) |
| `rebuild_mesh_library` | `() -> MeshLibrary` | Rebuilds the shared MeshLibrary from all registered tile sets |
| `get_tile_set_names` | `() -> Array[String]` | Returns names of all loaded tile sets |

| Signal | Signature | Emitted when |
|--------|-----------|-------------|
| `tile_set_imported` | `(name: String)` | A new tile set was imported and registered |
| `tile_set_changed` | `(name: String)` | Active tile set selection changed |
| `tile_set_updated` | `(name: String)` | A tile set was re-imported with updated meshes |

### TileSetImporter

Handles the .glb import pipeline: loading, mesh extraction, and validation.

| Method | Signature | Description |
|--------|-----------|-------------|
| `load_glb` | `(path: String) -> Array[Dictionary]` | Loads a .glb file, returns array of `{name: String, mesh: Mesh}` for each MeshInstance3D found |
| `validate_mesh_size` | `(mesh: Mesh, cell_size: Vector3) -> bool` | Checks if mesh AABB fits within the grid cell dimensions |
| `get_size_warnings` | `(meshes: Array[Dictionary], cell_size: Vector3) -> Array[String]` | Returns warning messages for non-conforming meshes |
| `copy_glb_to_assets` | `(source_path: String) -> String` | Copies .glb file to `assets/tile_sets/`, returns the new path |

### MeshLibraryBuilder (Modified)

Extended from 001-map-editor to support multiple tile sets.

| Method | Signature | Description |
|--------|-----------|-------------|
| `build_library` | `(tile_sets: Array[TileSetResource]) -> MeshLibrary` | Builds a MeshLibrary containing all meshes from all tile sets, plus error placeholder at ID 0 |
| `create_error_placeholder` | `() -> Mesh` | Returns the magenta error placeholder BoxMesh |
| `add_tile_set_meshes` | `(library: MeshLibrary, tile_set: TileSetResource) -> void` | Adds a single tile set's meshes to the library at the tile set's ID offset |

### TilePainter (Modified)

Extended to delegate to `TileSetManager` for paint/erase.

| Method | Signature | Description |
|--------|-----------|-------------|
| `paint_at` | `(cell: Vector3i) -> void` | Delegates to `TileSetManager.paint_cell()` instead of directly calling GridMap |
| `erase_at` | `(cell: Vector3i) -> void` | Delegates to `TileSetManager.erase_cell()` instead of directly calling GridMap |

### MapSerializer (Modified)

Extended for V2 format and V1 migration.

| Method | Signature | Description |
|--------|-----------|-------------|
| `save_map` | `(grid_map: GridMap, tile_set_manager: TileSetManager, path: String) -> Error` | Saves V2 format with tile set identity per cell |
| `load_map` | `(grid_map: GridMap, tile_set_manager: TileSetManager, path: String) -> Error` | Loads V1 or V2 format. V1 auto-migrates to "basic_cube" tile set. |

| Signal | Signature | Emitted when |
|--------|-----------|-------------|
| `map_migrated` | `(path: String, from_version: int)` | A map was auto-migrated from an older version |

### TileAssignmentDialog

UI dialog for visually assigning imported meshes to configuration slots.

| Method | Signature | Description |
|--------|-----------|-------------|
| `open` | `(meshes: Array[Dictionary], tile_set: TileSetResource, default_name: String) -> void` | Opens the dialog showing imported meshes, 47 config slots, and an editable tile set name field (pre-filled with default_name) |
| `close` | `() -> void` | Closes the dialog |

| Signal | Signature | Emitted when |
|--------|-----------|-------------|
| `assignment_confirmed` | `(tile_set: TileSetResource)` | Designer confirmed all assignments |
| `assignment_cancelled` | `()` | Designer cancelled the assignment |

## Signal Naming Convention

Per constitution Principle XI, all signals use **past tense** describing what already happened:
- `tile_set_imported` (not `import_tile_set`)
- `tile_set_changed` (not `change_tile_set`)
- `tile_set_updated` (not `update_tile_set`)
- `variant_assigned` (not `assign_variant`)
- `assignment_confirmed` (not `confirm_assignment`)
- `map_migrated` (not `migrate_map`)

## Input Mapping

| Input | Action |
|-------|--------|
| Left-click | Paint tile with active tile set at cursor position |
| Left-click + drag | Continuous paint along drag path |
| Right-click | Erase tile at cursor position |
| Right-click + drag | Continuous erase along drag path |
| WASD / Arrow keys | Pan camera |
| Mouse wheel up | Zoom in |
| Mouse wheel down | Zoom out |
| Tile palette click | Switch active tile set |
| Import button | Open file dialog to import .glb tile set |
