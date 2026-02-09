# Implementation Plan: Auto-Tiling for Grid Map

**Branch**: `002-auto-tiling` | **Date**: 2026-02-09 | **Spec**: [spec.md](spec.md)
**Input**: Feature specification from `/specs/002-auto-tiling/spec.md`

## Summary

Add a blob auto-tiling system to the existing map editor so that painted tiles automatically select the correct visual variant (from up to 47 neighbor configurations) and rotation. Tile variant meshes are authored in Blender, exported as .glb, and assigned to configuration slots via an in-editor visual drag-and-drop UI. Multiple tile sets can coexist on one map. The existing plain cube becomes a built-in tile set, and v1 maps auto-migrate on load.

## Technical Context

**Language/Version**: GDScript (statically typed) — Godot 4.6
**Primary Dependencies**: GridMap, MeshLibrary, Camera3D, GLTFDocument/GLTFState (all built-in Godot nodes/classes)
**Storage**: JSON files for map persistence (extended from 001 format to include tile set identity per cell)
**Testing**: Manual in-editor testing; GDScript assert + push_error for runtime validation
**Target Platform**: Desktop (Windows) — Godot Forward Plus renderer, D3D12
**Project Type**: Single Godot project
**Performance Goals**: 60 FPS with maps up to 256×256 cells; all auto-tile variant updates within a single frame
**Constraints**: GridMap cell placement must happen on main thread (godotengine/godot#63106); neighbor updates are O(8) per placement — bounded constant
**Scale/Scope**: Extends existing editor scene; adds ~6 new scripts, 1 new UI scene; ~13 unique meshes per tile set × multiple tile sets

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Status | Assessment |
|-----------|--------|------------|
| I. Frame Budget Sovereignty | PASS | Auto-tile recalculation is O(8) per placement (update placed cell + up to 8 neighbors). Bitmask lookup is O(1) per cell. Well within 16.6ms budget even for drag-painting. |
| II. Manager-Centric Architecture | N/A | Map editor is a tool, not gameplay runtime. No per-frame unit iteration. |
| III. Batch Rendering Discipline | PASS | All tile variants within a tile set share a single MeshLibrary. GridMap batches by octant. Multiple tile sets may increase draw calls proportional to visible tile sets × visible octants, but this is bounded for editor use. |
| IV. Temporal Load Distribution | N/A | No AI, pathfinding, or mass-unit logic in the editor. |
| V. GDScript Performance Discipline | PASS | Static typing enforced. Bitmask computation uses bitwise ops on integers. Lookup table is a Dictionary keyed by int. No hot loops beyond the 8-neighbor check. |
| VI. Flow-Field Navigation | N/A | Navigation is not part of the map editor. |
| VII. Object Pooling & Memory Contiguity | N/A | GridMap manages its own memory. MeshLibrary items are created once at import time. No runtime instantiate/queue_free during editing. |
| VIII. Level-of-Detail Scaling | N/A | Editor has one zoom level range, no LOD transitions needed. |
| IX. Observability & Stress Testing | DEFERRED | Performance overlay and stress test scene are not needed for the editor. Will be required when maps are loaded in gameplay. |
| X. Code Reuse Mandate | PASS | AutoTiler, TileSetManager, and MeshLibraryBuilder are designed as reusable scripts separable from the editor scene. The blob bitmask logic is a pure data utility. |
| XI. Signal Conventions | PASS | New signals will use past tense: `tile_set_imported`, `tile_set_changed`, `variant_assigned`, `map_migrated`. |
| XII. Fail-Loud Development | PASS | Missing tile variants display loud error placeholder. push_error() on invalid imports, missing tile sets, migration failures. Assert on bitmask table integrity. |

**Gate result**: PASS — No violations. Principle IX deferred with justification (editor tool, not gameplay system).

## Project Structure

### Documentation (this feature)

```text
specs/002-auto-tiling/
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
    map_editor.tscn              # Main editor scene (extended with tile palette UI)
    map_editor.gd                # Scene root: orchestration + input routing (modified)
    tile_assignment_dialog.tscn  # Visual assignment UI for mapping meshes → config slots
    tile_assignment_dialog.gd    # Assignment dialog logic

scripts/
  map_editor/
    tile_painter.gd              # Mouse-to-grid raycasting + paint/erase (modified for auto-tile)
    map_serializer.gd            # JSON save/load (extended for v2 format + migration)
    editor_camera.gd             # Camera pivot/arm/zoom controls (unchanged)
    mesh_library_builder.gd      # Runtime MeshLibrary creation (extended for tile sets)
    auto_tiler.gd                # Blob bitmask calculation + variant/rotation lookup
    tile_set_resource.gd         # TileSet data: name, variant meshes, config→item mapping
    tile_set_manager.gd          # Manages loaded tile sets, palette state, built-in cube set
    tile_set_importer.gd         # GLB import pipeline: load scene, extract meshes, validate

assets/
  tile_sets/                     # Imported tile set .glb files + saved tile set definitions

maps/                            # Saved map files (*.json, now v2 format)
```

**Structure Decision**: Extends the existing Godot-standard layout from 001-map-editor. New scripts are added to `scripts/map_editor/` following the same pattern. A new `assets/tile_sets/` directory holds imported Blender exports and saved tile set configuration files. Two new scene files are added for the tile assignment UI dialog.

## Complexity Tracking

> No violations to track. All constitution principles either pass or are not applicable to this editor tool.