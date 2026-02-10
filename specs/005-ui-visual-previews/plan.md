# Implementation Plan: UI Visual Previews for Tile Set Importer

**Branch**: `005-ui-visual-previews` | **Date**: 2026-02-10 | **Spec**: [spec.md](spec.md)
**Input**: Feature specification from `/specs/005-ui-visual-previews/spec.md`

## Summary

Enhance the `TileAssignmentDialog` with visual aids to streamline the mesh-to-slot mapping process. This includes displaying connection diagrams using Monospace ASCII art (aligned to Blender coordinate standards) for each configuration slot and generating static Texture2D previews for imported `ArrayMesh` resources.

## Technical Context

**Language/Version**: GDScript (statically typed) - Godot 4.6
**Primary Dependencies**: Godot UI (BoxContainer, TextureRect, Label), Viewport (for off-screen rendering)
**Storage**: In-memory caching of Texture2D thumbnails (strictly session-based; non-persistent).
**Testing**: Manual visual verification in the Godot Editor
**Target Platform**: Godot Editor tool
**Project Type**: Single Godot project
**Performance Goals**: Mesh previews load in < 100ms; 60 FPS UI responsiveness
**Constraints**: ASCII diagrams must use Monospace font; coordinate system: Up=+Y (Blender), Right=+X (Blender)
**Scale/Scope**: 15 canonical shapes; support for 50+ imported meshes with scrolling

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Status | Notes |
|-----------|--------|-------|
| I. Frame Budget Sovereignty | N/A | Editor tool - no unit count dimension |
| II. Manager-Centric Architecture | PASS | UI logic encapsulated in dialog script |
| III. Batch Rendering Discipline | N/A | Standard Control node rendering |
| IV. Temporal Load Distribution | PASS | Thumbnail generation is one-time per mesh |
| V. GDScript Performance Discipline | PASS | Static typing mandatory in all modified files |
| VI. Flow-Field Navigation | N/A | |
| VII. Object Pooling & Memory Contiguity | N/A | UI lifecycle (queue_free is acceptable) |
| VIII. Level-of-Detail Scaling | N/A | |
| IX. Observability & Stress Testing | PASS | Error logging for failed renders/loads |
| X. Code Reuse Mandate | PASS | Extending existing TileAssignmentDialog patterns |
| XI. Signal Conventions | PASS | Maintaining existing assignment signals |
| XII. Fail-Loud Development & Testability | PASS | Using push_error for failed thumbnail generation |

**GATE RESULT: PASS**

## Project Structure

### Documentation (this feature)

```text
specs/005-ui-visual-previews/
├── plan.md              # This file
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/           # Phase 1 output
└── tasks.md             # Phase 2 output
```

### Source Code (repository root)

```text
scenes/
  map_editor/
    tile_assignment_dialog.gd # UI logic for diagrams and preview selection
    tile_assignment_dialog.tscn # UI layout updates for preview display
scripts/
  map_editor/
    thumbnail_generator.gd   # New utility for rendering ArrayMesh to Texture2D
```

**Structure Decision**: Single project. Modifications to existing UI scene/script and addition of a rendering utility.

## Complexity Tracking

> No violations.
