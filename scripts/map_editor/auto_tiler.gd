class_name AutoTiler
extends RefCounted
## Pure data utility for blob bitmask computation and variant lookup.
## No scene dependencies. See research.md R-003 and contracts/editor-api.md AutoTiler.

# Bitmask bit positions (research.md R-003).
const BIT_NW: int = 1
const BIT_N: int = 2
const BIT_NE: int = 4
const BIT_W: int = 8
const BIT_E: int = 16
const BIT_SW: int = 32
const BIT_S: int = 64
const BIT_SE: int = 128

# GridMap Y-axis orientation indices (research.md R-002).
const Y_ROT_0: int = 0
const Y_ROT_90: int = 1
const Y_ROT_180: int = 2
const Y_ROT_270: int = 3

# MeshLibrary item ID 0 is reserved for the error placeholder mesh.
const ERROR_ITEM_ID: int = 0

# 8-directional neighbor offsets (N, NE, E, SE, S, SW, W, NW).
const NEIGHBOR_OFFSETS: Array[Vector3i] = [
	Vector3i(0, 0, -1),   # N
	Vector3i(1, 0, -1),   # NE
	Vector3i(1, 0, 0),    # E
	Vector3i(1, 0, 1),    # SE
	Vector3i(0, 0, 1),    # S
	Vector3i(-1, 0, 1),   # SW
	Vector3i(-1, 0, 0),   # W
	Vector3i(-1, 0, -1),  # NW
]

# The 15 canonical bitmask values — South-heavy baseline (research.md R-003).
const CANONICAL_BITMASKS: Array[int] = [
	0,    # Shape 1:  Isolated
	64,   # Shape 2:  End cap (S)
	66,   # Shape 3:  Straight (N+S)
	72,   # Shape 4:  Outer corner (S+W)
	104,  # Shape 5:  Inner corner (S+SW+W)
	88,   # Shape 6:  T-junction bare (E+W+S)
	216,  # Shape 7:  T-junction 1 corner (E+W+S+SE)
	120,  # Shape 8:  T-junction 1 corner (E+W+S+SW)
	248,  # Shape 9:  T-junction 2 corners (E+W+S+SE+SW)
	90,   # Shape 10: Cross bare (N+E+S+W)
	94,   # Shape 11: Cross 1 corner (N+E+S+W+NE)
	222,  # Shape 12: Cross 2 adjacent corners (N+E+S+W+NE+SE)
	126,  # Shape 13: Cross 2 opposite corners (N+E+S+W+NE+SW)
	254,  # Shape 14: Cross 3 corners (N+E+S+W+NE+SE+SW)
	255,  # Shape 15: Full (all 8)
]

# How many distinct rotations each shape produces.
const _ROTATIONS_PER_SHAPE: Array[int] = [1, 4, 2, 4, 4, 4, 4, 4, 4, 1, 4, 4, 2, 4, 1]

# Maps CW pattern rotation count → GridMap orientation index.
# For South-pointing meshes: 0 CW (S) → 0, 1 CW (W) → 16, 2 CW (N) → 10, 3 CW (E) → 22.
const _ORIENTATION_FOR_CW_STEPS: Array[int] = [0, 16, 10, 22]


static func compute_bitmask(cell: Vector3i, cell_sets: Dictionary, tile_set_name: String) -> int:
	var mask: int = 0
	var n: bool = cell_sets.get(cell + Vector3i(0, 0, -1), "") == tile_set_name
	var s: bool = cell_sets.get(cell + Vector3i(0, 0, 1), "") == tile_set_name
	var e: bool = cell_sets.get(cell + Vector3i(1, 0, 0), "") == tile_set_name
	var w: bool = cell_sets.get(cell + Vector3i(-1, 0, 0), "") == tile_set_name

	if n: mask |= BIT_N
	if e: mask |= BIT_E
	if s: mask |= BIT_S
	if w: mask |= BIT_W
	if n and w and cell_sets.get(cell + Vector3i(-1, 0, -1), "") == tile_set_name: mask |= BIT_NW
	if n and e and cell_sets.get(cell + Vector3i(1, 0, -1), "") == tile_set_name: mask |= BIT_NE
	if s and w and cell_sets.get(cell + Vector3i(-1, 0, 1), "") == tile_set_name: mask |= BIT_SW
	if s and e and cell_sets.get(cell + Vector3i(1, 0, 1), "") == tile_set_name: mask |= BIT_SE

	return mask


static func get_variant(bitmask: int, table: Dictionary) -> Array:
	if table.has(bitmask):
		return table[bitmask]
	return [ERROR_ITEM_ID, 0]


static func build_lookup_table(tile_set: TileSetResource) -> Dictionary:
	var table: Dictionary = {}

	for i: int in range(CANONICAL_BITMASKS.size()):
		var canonical: int = CANONICAL_BITMASKS[i]
		var num_rotations: int = _ROTATIONS_PER_SHAPE[i]

		var has_assignment: bool = tile_set.assignments.has(canonical)
		var item_id: int = (tile_set.item_id_offset + i) if has_assignment else ERROR_ITEM_ID

		var rotated: int = canonical
		for r: int in range(num_rotations):
			if r > 0:
				rotated = _rotate_bitmask_cw(rotated)
			var orientation: int = _ORIENTATION_FOR_CW_STEPS[r] if has_assignment else 0
			table[rotated] = [item_id, orientation]

	assert(table.size() == 47, "AutoTiler: Lookup table must have exactly 47 entries, got %d" % table.size())
	return table


static func get_affected_neighbors(cell: Vector3i) -> Array[Vector3i]:
	var neighbors: Array[Vector3i] = []
	for offset: Vector3i in NEIGHBOR_OFFSETS:
		neighbors.append(cell + offset)
	return neighbors


## Rotates a bitmask pattern 90° clockwise (N→E, E→S, S→W, W→N, etc.).
static func _rotate_bitmask_cw(mask: int) -> int:
	var result: int = 0
	if mask & BIT_N:  result |= BIT_E
	if mask & BIT_NE: result |= BIT_SE
	if mask & BIT_E:  result |= BIT_S
	if mask & BIT_SE: result |= BIT_SW
	if mask & BIT_S:  result |= BIT_W
	if mask & BIT_SW: result |= BIT_NW
	if mask & BIT_W:  result |= BIT_N
	if mask & BIT_NW: result |= BIT_NE
	return result
