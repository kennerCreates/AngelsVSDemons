# Contracts: Map Editor — Tile Drawing

**Branch**: `001-map-editor` | **Date**: 2026-02-08

This is a Godot application (not a web service), so contracts are defined as script interfaces and signal conventions rather than REST/GraphQL endpoints.

## Script Interfaces

### MapEditorMain (scene root)

The main editor scene orchestrating all subsystems.

| Responsibility           | Method / Signal                          |
|--------------------------|------------------------------------------|
| Scene entry point        | `_ready()` — initializes GridMap, camera, MeshLibrary |
| Input routing            | `_unhandled_input(event)` — dispatches paint/erase/camera |

### TilePainter

Handles mouse-to-grid translation and paint/erase operations.

| Method                   | Signature                                         | Description                                   |
|--------------------------|---------------------------------------------------|-----------------------------------------------|
| `screen_to_grid_cell`    | `(screen_pos: Vector2) -> Vector3i`               | Converts screen position to grid cell via plane intersection |
| `paint_at`               | `(cell: Vector3i) -> void`                        | Places land tile at cell if empty              |
| `erase_at`               | `(cell: Vector3i) -> void`                        | Removes tile at cell if occupied               |
| `is_within_bounds`       | `(cell: Vector3i) -> bool`                        | Checks if cell is within map boundaries        |

| Signal                   | Signature                                         | Emitted when                                  |
|--------------------------|---------------------------------------------------|-----------------------------------------------|
| `tile_painted`           | `(cell: Vector3i)`                                | A tile was successfully placed                |
| `tile_erased`            | `(cell: Vector3i)`                                | A tile was successfully removed               |

### MapSerializer

Handles save/load operations.

| Method                   | Signature                                         | Description                                   |
|--------------------------|---------------------------------------------------|-----------------------------------------------|
| `save_map`               | `(grid_map: GridMap, path: String) -> Error`       | Serializes GridMap state to JSON file         |
| `load_map`               | `(grid_map: GridMap, path: String) -> Error`       | Deserializes JSON file into GridMap           |
| `validate_map_file`      | `(path: String) -> bool`                           | Checks if file is valid map JSON              |

| Signal                   | Signature                                         | Emitted when                                  |
|--------------------------|---------------------------------------------------|-----------------------------------------------|
| `map_saved`              | `(path: String)`                                  | Map was successfully saved                    |
| `map_loaded`             | `(path: String)`                                  | Map was successfully loaded                   |
| `load_failed`            | `(path: String, error: String)`                   | Load failed with error message                |

### EditorCamera

Controls camera pan and zoom.

| Method                   | Signature                                         | Description                                   |
|--------------------------|---------------------------------------------------|-----------------------------------------------|
| `pan`                    | `(direction: Vector2, delta: float) -> void`       | Moves camera pivot on XZ plane               |
| `zoom`                   | `(amount: float) -> void`                          | Adjusts camera distance along viewing axis    |

| Export                   | Type    | Default | Description                            |
|--------------------------|---------|---------|----------------------------------------|
| `pan_speed`              | float   | 20.0    | Units per second for pan               |
| `zoom_speed`             | float   | 2.0     | Units per scroll step                  |
| `zoom_min`               | float   | 5.0     | Minimum zoom distance                  |
| `zoom_max`               | float   | 40.0    | Maximum zoom distance                  |
| `camera_pitch_deg`       | float   | -35.0   | Downward pitch angle for isometric look|

## Signal Naming Convention

Per constitution Principle XI, all signals use **past tense** describing what already happened:
- `tile_painted` (not `paint_tile`)
- `tile_erased` (not `erase_tile`)
- `map_saved` (not `save_map`)
- `map_loaded` (not `load_map`)
- `load_failed` (not `fail_load`)

## Input Mapping

| Input                    | Action                                            |
|--------------------------|---------------------------------------------------|
| Left-click               | Paint land tile at cursor position                |
| Left-click + drag        | Continuous paint along drag path                  |
| Right-click              | Erase tile at cursor position                     |
| Right-click + drag       | Continuous erase along drag path                  |
| WASD / Arrow keys        | Pan camera                                        |
| Mouse wheel up           | Zoom in                                           |
| Mouse wheel down         | Zoom out                                          |
