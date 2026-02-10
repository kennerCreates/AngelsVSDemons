# Research: UI Visual Previews for Tile Set Importer

**Feature**: 005-ui-visual-previews
**Date**: 2026-02-10

## R-001: Thumbnail Generation via SubViewport

**Decision**: Use a dedicated `SubViewport` with a `Camera3D` and `MeshInstance3D` to render thumbnails to `Texture2D`.

**Rationale**: To generate a "photo" of an `ArrayMesh` without a live viewport for every item (which would be resource-intensive), we can perform a "one-frame render". By assigning the mesh to a `MeshInstance3D` inside a `SubViewport`, waiting for one frame (or using `RenderingServer` directly), and then grabbing the texture, we get a static `ViewportTexture` that can be converted to an `ImageTexture` for caching.

**Alternatives considered**:
- **Live SubViewports**: Too much overhead for 50+ list items.
- **Pre-rendered Assets**: Requires artists to manually create thumbnails, violating the "automatic" spirit of the tool.

## R-002: Monospace Font for ASCII Diagrams

**Decision**: Load a built-in or system Monospace font (e.g., JetBrains Mono if available, or Godot's default monospace) for the `Label` nodes displaying ASCII art.

**Rationale**: Standard proportional fonts break ASCII alignment. Using a monospace font ensures that the "up is Y forward" and "right is X forward" diagrams remain visually accurate across all resolutions.

## R-003: Blender to Godot Coordinate Mapping (UI)

**Decision**: Align UI "Up" with Blender "+Y" and UI "Right" with Blender "+X".

**Rationale**: Artists authored assets in Blender. In Blender top-down view:
- **Up** is +Y (Forward).
- **Right** is +X (Right).
- **Down** is -Y (Back).
- **Left** is -X (Left).

Godot's `AutoTiler` logic (from 004-fix-autotiling-alignment) uses:
- **North (-Z)** corresponds to Blender **+Y**.
- **East (+X)** corresponds to Blender **+X**.
- **South (+Z)** corresponds to Blender **-Y**.
- **West (-X)** corresponds to Blender **-X**.

The ASCII diagrams must map:
```text
   [Blender +Y]
        |
[-X] -- + -- [+X]
        |
   [Blender -Y]
```
To the bitmask directions:
```text
      [North]
         |
[West] --+-- [East]
         |
      [South]
```
This ensures the artist sees the same orientation in the menu as they did in Blender.
