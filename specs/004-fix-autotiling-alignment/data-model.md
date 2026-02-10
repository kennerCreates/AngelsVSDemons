# Data Model: Autotiling Logic

## AutoTiler Canonical Shapes (South-Heavy)

The system recognizes 15 canonical shapes. For asymmetrical shapes, the "base" mesh (0° rotation) is modeled facing **South** (+Z in Godot).

| ID | Shape | Canonical Bitmask | Neighbors |
|----|-------|-------------------|-----------|
| 1 | Isolated | 0 | None |
| 2 | End Cap | 64 | S |
| 3 | Straight | 66 | N, S |
| 4 | Outer Corner | 72 | S, W |
| 5 | Inner Corner | 104 | S, SW, W |
| 6 | T-Junction Bare | 88 | E, W, S |
| 7 | T-Junction + 1 Corner | 216 | E, W, S, SE |
| 8 | T-Junction + 1 Corner | 120 | E, W, S, SW |
| 9 | T-Junction + 2 Corners | 248 | E, W, S, SE, SW |
| 10 | Cross Bare | 90 | N, E, S, W |
| 11 | Cross + 1 Corner | 94 | N, E, S, W, NE |
| 12 | Cross + 2 Adj Corners | 222 | N, E, S, W, NE, SE |
| 13 | Cross + 2 Opp Corners | 126 | N, E, S, W, NE, SW |
| 14 | Cross + 3 Corners | 254 | N, E, S, W, NE, SE, SW |
| 15 | Full | 255 | All 8 |

## Bitmask Definition (Packed Byte)

| Bit | Direction | Vector3i Offset |
|-----|-----------|-----------------|
| 1 | NW | (-1, 0, -1) |
| 2 | N | (0, 0, -1) |
| 4 | NE | (1, 0, -1) |
| 8 | W | (-1, 0, 0) |
| 16 | E | (1, 0, 0) |
| 32 | SW | (-1, 0, 1) |
| 64 | S | (0, 0, 1) |
| 128 | SE | (1, 0, 1) |

## GridMap Mapping

Each cell in the `TileSetManager` persists its identity as a `String` (tile set name) at a specific `Vector3i` coordinate. The `AutoTiler` samples neighbors to compute the bitmask and selects the `[item_id, orientation]` pair from the `TileSetResource.lookup_table`.
