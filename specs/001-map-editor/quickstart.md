# Quickstart: Map Editor — Tile Drawing

**Branch**: `001-map-editor` | **Date**: 2026-02-08

## Prerequisites

- Godot 4.6 with Forward Plus renderer
- Jolt Physics plugin enabled
- GDScript (statically typed per constitution)

## Project Structure

```text
scenes/
  map_editor/
    map_editor.tscn          # Main editor scene
    map_editor.gd            # Scene root script (orchestration)

scripts/
  map_editor/
    tile_painter.gd          # Mouse-to-grid + paint/erase logic
    map_serializer.gd        # Save/load JSON map files
    editor_camera.gd         # Camera pan/zoom controls
    mesh_library_builder.gd  # Runtime MeshLibrary creation

maps/                        # Saved map files (*.json)
```

## Scene Tree

```text
MapEditor (Node3D)                    [map_editor.gd]
├── GridMap                           [mesh_library set at runtime]
├── CameraPivot (Node3D)             [pans on XZ]
│   └── CameraArm (Node3D)          [pitched at ~35°]
│       └── Camera3D                 [perspective, z-offset = zoom]
├── WorldEnvironment                 [basic lighting]
│   └── DirectionalLight3D           [sun-like, angled]
└── UI (CanvasLayer)
    └── MarginContainer
        └── HBoxContainer
            ├── SaveButton (Button)
            └── LoadButton (Button)
```

## How to Run

1. Open `scenes/map_editor/map_editor.tscn` in Godot
2. Press F5 (or set as main scene)
3. Left-click to paint land tiles
4. Right-click to erase tiles
5. WASD to pan, mouse wheel to zoom
6. Use Save/Load buttons to persist maps

## Key Implementation Notes

- **Raycasting**: Plane intersection on y=0 plane, not physics raycast. See research.md R-001.
- **Input handling**: `_unhandled_input` so UI buttons consume events first. See research.md R-002.
- **Save format**: JSON with version field. See research.md R-003 and data-model.md.
- **MeshLibrary**: Built at runtime with a single BoxMesh item (ID 0 = land). See research.md R-004.
- **Static typing**: All GDScript files must use static types per constitution Principle V.
- **Signals**: Past-tense naming per constitution Principle XI.
