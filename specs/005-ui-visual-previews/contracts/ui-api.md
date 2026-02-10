# UI Logic Contracts

## ThumbnailGenerator Utility

```gdscript
static func generate_thumbnail(mesh: ArrayMesh, size: Vector2i = Vector2i(128, 128)) -> Texture2D
```
- **Inputs**: ArrayMesh to render, target resolution.
- **Output**: A static Texture2D.
- **Logic**: Off-screen render using a SubViewport; uses standard 3/4 perspective camera.

## ASCII Diagram Constants

The following ASCII strings are mapped to the 15 canonical bitmasks.

| Bitmask | Label | ASCII Diagram |
|---------|-------|---------------|
| 0 | Isolated | `· · ·\n· O ·\n· · ·` |
| 64 | End Cap (S) | `· · ·\n· O ·\n· ■ ·` |
| 66 | Straight (N-S) | `· ■ ·\n· O ·\n· ■ ·` |
| 72 | Outer Corner (S-W) | `· · ·\n■ O ·\n· ■ ·` |
| 104 | Inner Corner (S-SW-W) | `· · ·\n■ O ·\n■ ■ ·` |
| 88 | T-Junction (E-W-S) | `· · ·\n■ O ■\n· ■ ·` |
| 216 | T-Junc + SE Corner | `· · ·\n■ O ■\n· ■ ■` |
| 120 | T-Junc + SW Corner | `· · ·\n■ O ■\n■ ■ ·` |
| 248 | T-Junc + 2 Corners | `· · ·\n■ O ■\n■ ■ ■` |
| 90 | Cross Bare | `· ■ ·\n■ O ■\n· ■ ·` |
| 94 | Cross + NE Corner | `· ■ ■\n■ O ■\n· ■ ·` |
| 222 | Cross + NE & SE | `· ■ ■\n■ O ■\n· ■ ■` |
| 126 | Cross + NE & SW | `· ■ ■\n■ O ■\n■ ■ ·` |
| 254 | Cross + 3 Corners | `· ■ ■\n■ O ■\n■ ■ ■` |
| 255 | Full | `■ ■ ■\n■ O ■\n■ ■ ■` |
