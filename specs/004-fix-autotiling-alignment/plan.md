# Implementation Plan: Fix Autotiling Mesh Alignment

**Branch**: `004-fix-autotiling-alignment` | **Date**: 2026-02-10 | **Spec**: [spec.md](spec.md)
**Input**: Feature specification from `/specs/004-fix-autotiling-alignment/spec.md`

## Summary

Fix the autotiling mesh alignment issues by standardizing the coordinate system and orientation mapping. We will enforce a "South-Heavy" modeling convention in Blender and update the `AutoTiler` logic to correctly rotate meshes based on Godot 4's `GridMap` orientation indices.

## Technical Context

**Language/Version**: GDScript (statically typed) - Godot 4.6  
**Primary Dependencies**: GridMap, MeshLibrary, AutoTiler (existing utility)  
**Storage**: JSON for map files, .res for mesh resources  
**Testing**: Manual visual testing in the Godot editor  
**Target Platform**: Desktop (Windows/Linux) - Godot editor tool
**Project Type**: Single Godot project  
**Performance Goals**: 60 FPS during editor paint/erase operations  
**Constraints**: Editor-only tool; must remain consistent with 16m grid refinements  
**Scale/Scope**: 64x64 grid, 15 canonical tile shapes, 47 rotated variants

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Status | Notes |
|-----------|--------|-------|
| I. Frame Budget Sovereignty | N/A | Editor tool - no unit count dimension |
| II. Manager-Centric Architecture | N/A | Editor tool - standard Node3D/GridMap appropriate |
| III. Batch Rendering Discipline | N/A | GridMap handles batching natively |
| IV. Temporal Load Distribution | N/A | Editor tool - no AI/pathfinding |
| V. GDScript Performance Discipline | PASS | Static typing mandatory; using existing optimized AutoTiler |
| VI. Flow-Field Navigation | N/A | Editor tool |
| VII. Object Pooling & Memory Contiguity | N/A | Editor tool lifecycle |
| VIII. Level-of-Detail Scaling | N/A | |
| IX. Observability & Stress Testing | N/A | |
| X. Code Reuse Mandate | PASS | Reusing and refining existing AutoTiler/TileSetManager logic |
| XI. Signal Conventions | PASS | Existing signal patterns maintained |
| XII. Fail-Loud Development & Testability | PASS | Using assert and push_error for diagnostic validation |

**GATE RESULT: PASS**

## Project Structure

### Documentation (this feature)

```text
specs/004-fix-autotiling-alignment/
├── plan.md              # This file
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/           # Phase 1 output
│   └── editor-api.md    # Updated API/Logic contracts
└── tasks.md             # Phase 2 output
```

### Source Code (repository root)

```text
scenes/
  map_editor/
    tile_assignment_dialog.gd # Update SHAPE_LABELS
scripts/
  map_editor/
    auto_tiler.gd            # Update bitmasks and orientation mapping
    tile_painter.gd          # Plane epsilon refinement
    tile_set_manager.gd      # Update placeholder cube size and alignment
    tile_set_resource.gd     # No changes anticipated
```

**Structure Decision**: Single project. Modifications to existing map editor scripts and scenes.

## Complexity Tracking

> No violations.