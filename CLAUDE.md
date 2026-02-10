# AngelsVSDemons Development Guidelines

Auto-generated from all feature plans. Last updated: 2026-02-08

## Active Technologies
- GDScript (statically typed) — Godot 4.6 + GridMap, MeshLibrary, Camera3D, GLTFDocument/GLTFState (all built-in Godot nodes/classes) (002-auto-tiling)
- JSON files for map persistence (extended from 001 format to include tile set identity per cell) (002-auto-tiling)
- GDScript (statically typed) — Godot 4.6 + GridMap, MeshLibrary, Camera3D, ResourceLoader (all built-in Godot) (003-editor-tile-refinements)
- JSON files for map persistence (V2 format, unchanged) and .res binary resource files for meshes (003-editor-tile-refinements)

- GDScript (statically typed) — Godot 4.6 + GridMap, MeshLibrary, Camera3D (all built-in Godot nodes) (001-map-editor)
- JSON files for map persistence (custom format, see data-model.md) (001-map-editor)

## Project Structure

```text
scenes/
  map_editor/
    map_editor.tscn
    map_editor.gd

scripts/
  map_editor/
    tile_painter.gd
    map_serializer.gd
    editor_camera.gd
    mesh_library_builder.gd

maps/
```

## Commands

Open `scenes/map_editor/map_editor.tscn` in Godot Editor and press F5

## Code Style

GDScript: Static typing mandatory. Signals in past tense. See `.specify/memory/constitution.md` for full coding standards.

## Recent Changes
- 003-editor-tile-refinements: Added GDScript (statically typed) — Godot 4.6 + GridMap, MeshLibrary, Camera3D, ResourceLoader (all built-in Godot)
- 002-auto-tiling: Added GDScript (statically typed) — Godot 4.6 + GridMap, MeshLibrary, Camera3D, GLTFDocument/GLTFState (all built-in Godot nodes/classes)

- 001-map-editor: Added GDScript (statically typed) — Godot 4.6 + GridMap, MeshLibrary, Camera3D (all built-in Godot nodes)

<!-- MANUAL ADDITIONS START -->
<!-- MANUAL ADDITIONS END -->
