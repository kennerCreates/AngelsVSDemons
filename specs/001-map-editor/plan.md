# Implementation Plan: Map Editor — Tile Drawing

**Branch**: `001-map-editor` | **Date**: 2026-02-08 | **Spec**: [spec.md](spec.md)
**Input**: Feature specification from `/specs/001-map-editor/spec.md`

## Summary

Build a map editor for the AngelsVSDemons RTS game that allows designers to paint and erase land tiles on a 3D grid using GridMap. The editor uses a perspective camera at a near-isometric angle, left-click to paint, right-click to erase, WASD/wheel for camera control, and JSON for map persistence. A single BoxMesh tile type (land) against empty void.

## Technical Context

**Language/Version**: GDScript (statically typed) — Godot 4.6
**Primary Dependencies**: GridMap, MeshLibrary, Camera3D (all built-in Godot nodes)
**Storage**: JSON files for map persistence (custom format, see data-model.md)
**Testing**: Manual in-editor testing; GDScript assert + push_error for runtime validation
**Target Platform**: Desktop (Windows) — Godot Forward Plus renderer, D3D12
**Project Type**: Single Godot project
**Performance Goals**: 60 FPS with maps up to 256×256 cells (65,536 tiles)
**Constraints**: All tile operations must complete within a single frame; main-thread only for GridMap operations (godotengine/godot#63106)
**Scale/Scope**: Single editor scene, 4 scripts, 1 scene file

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Status | Assessment |
|-----------|--------|------------|
| I. Frame Budget Sovereignty | PASS | Map editor operates at 60 FPS. GridMap octant rendering is O(visible octants), not O(total cells). Paint/erase is O(1) per cell. |
| II. Manager-Centric Architecture | N/A | Map editor is a tool, not gameplay runtime. No per-frame unit iteration needed. GridMap manages its own internal state. |
| III. Batch Rendering Discipline | PASS | GridMap uses internal octant batching. All land tiles share one BoxMesh + one material = 1 draw call per visible octant. |
| IV. Temporal Load Distribution | N/A | No AI, pathfinding, or mass-unit logic in the editor. |
| V. GDScript Performance Discipline | PASS | Static typing enforced. Plane intersection is O(1). Cell deduplication avoids redundant GridMap calls. No hot loops. |
| VI. Flow-Field Navigation | N/A | Navigation is not part of the map editor. |
| VII. Object Pooling & Memory Contiguity | N/A | GridMap manages its own memory. No `queue_free()`/`instantiate()` during editing. |
| VIII. Level-of-Detail Scaling | N/A | Editor has one zoom level range, no LOD transitions needed. |
| IX. Observability & Stress Testing | DEFERRED | Performance overlay and stress test scene are not needed for the editor MVP. Will be required when the maps are loaded in gameplay. |
| X. Code Reuse Mandate | PASS | MapSerializer and TilePainter are designed as reusable scripts separable from the editor scene. |
| XI. Signal Conventions | PASS | All signals use past tense: `tile_painted`, `tile_erased`, `map_saved`, `map_loaded`, `load_failed`. |
| XII. Fail-Loud Development | PASS | `push_error()` on invalid file load, validation failures. Assert on unexpected states. |

**Gate result**: PASS — No violations. Principle IX deferred with justification (editor tool, not gameplay system).

## Project Structure

### Documentation (this feature)

```text
specs/001-map-editor/
├── plan.md              # This file
├── research.md          # Phase 0: technology decisions
├── data-model.md        # Phase 1: entity definitions
├── quickstart.md        # Phase 1: setup and run guide
├── contracts/           # Phase 1: script interfaces
│   └── editor-api.md   # Method signatures, signals, input mapping
└── tasks.md             # Phase 2 output (/speckit.tasks command)
```

### Source Code (repository root)

```text
scenes/
  map_editor/
    map_editor.tscn          # Main editor scene (scene tree)
    map_editor.gd            # Scene root: orchestration + input routing

scripts/
  map_editor/
    tile_painter.gd          # Mouse-to-grid raycasting + paint/erase
    map_serializer.gd        # JSON save/load for map data
    editor_camera.gd         # Camera pivot/arm/zoom controls
    mesh_library_builder.gd  # Runtime MeshLibrary creation (BoxMesh land tile)

maps/                        # Saved map files (*.json)
```

**Structure Decision**: Godot-standard layout with scenes/ for `.tscn` files and scripts/ for reusable `.gd` files. Scripts are separated from scenes to support reuse (e.g., MapSerializer can be used by gameplay runtime to load maps). Maps directory holds user-created map files outside of Godot's resource system.

## Complexity Tracking

> No violations to track. All constitution principles either pass or are not applicable to this editor tool.
