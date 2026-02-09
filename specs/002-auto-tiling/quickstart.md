# Quickstart: Auto-Tiling for Grid Map

**Branch**: `002-auto-tiling` | **Date**: 2026-02-09

## Prerequisites

- Godot 4.6 installed
- Project opened in Godot Editor
- Blender installed (for creating tile set models)

## Run the Editor

1. Open `scenes/map_editor/map_editor.tscn` in Godot Editor
2. Press F5 (or click Play)
3. The map editor opens with the built-in "basic_cube" tile set selected

## Basic Painting (with auto-tiling)

1. Left-click on the grid to paint tiles
2. Tiles automatically display the correct variant based on neighbors:
   - A single tile appears as the "isolated" variant
   - Adjacent tiles form edges, corners, and inner corners
3. Right-click to erase tiles
4. Observe that neighbors update in real time as you paint/erase

## Import a Tile Set from Blender

### Create Tile Meshes in Blender

1. Open Blender and create a new project
2. Model up to 15 unique tile variant meshes (see research.md R-003 for the list):
   - Each mesh should fit within a 1×1×1 unit cube (the grid cell size)
   - Name each mesh descriptively (e.g., `cliff_isolated`, `cliff_straight`, `cliff_corner`)
3. Ensure all meshes are at the scene root level (not nested)
4. Export as `.glb`: File → Export → glTF 2.0 (.glb)

### Import into the Editor

1. In the running map editor, click the "Import Tile Set" button
2. Select the `.glb` file you exported from Blender
3. The visual assignment dialog opens:
   - Left side: your imported meshes with 3D previews
   - Right side: 47 configuration slots showing neighbor patterns
4. Drag each mesh onto its corresponding configuration slot
5. The system shows warnings for:
   - Meshes that don't fit the grid cell dimensions
   - Configuration slots that are still empty (will show error placeholder)
6. Click "Confirm" to register the tile set

### Paint with the New Tile Set

1. The new tile set appears in the tile palette
2. Click on it to make it the active tile set
3. Paint on the grid — tiles auto-tile with the correct variants and rotations

## Multiple Tile Sets

1. Import additional tile sets following the same process
2. Switch between tile sets by clicking them in the palette
3. Each tile set auto-tiles independently — cliff tiles don't interact with building tiles

## Save and Load

1. Click "Save" → maps are saved in V2 JSON format with tile set identity per cell
2. Click "Load" → maps load and all auto-tile variants are recalculated
3. Loading a V1 map (from 001-map-editor) auto-migrates it to use the "basic_cube" tile set

## Re-Import a Tile Set

1. Edit your meshes in Blender and re-export the `.glb`
2. In the editor, click "Import Tile Set" and select the same `.glb`
3. The assignment dialog opens with previous assignments preserved
4. Adjust assignments if needed, then confirm
5. All tiles on the map using that tile set update with the new meshes

## Validation Scenarios

### Auto-Tile Correctness

- [ ] Paint a single tile → appears as "isolated" variant
- [ ] Paint two adjacent tiles → both update to "end cap" variants
- [ ] Paint an L-shape → corner tiles display "outer corner" variant
- [ ] Paint a 2×2 block → all tiles show "inner corner" variant
- [ ] Erase a tile from the middle of a cluster → neighbors update correctly
- [ ] Paint a 20-tile winding path → all variants correct without manual adjustment

### Import Pipeline

- [ ] Import a .glb with 15 meshes → all meshes listed in assignment dialog
- [ ] Assign meshes to config slots → previews display correctly
- [ ] Confirm with missing slots → error placeholder appears when painting those configs
- [ ] Import a mesh larger than cell size → warning displayed

### Multiple Tile Sets

- [ ] Load 2 tile sets → both appear in palette
- [ ] Paint with each → auto-tiling is independent per set
- [ ] Adjacent tiles from different sets → no cross-set interaction

### Save/Load

- [ ] Save a map with auto-tiles → load it back → 100% visual fidelity
- [ ] Load a V1 map → auto-migrates to "basic_cube" tile set
- [ ] Load a map referencing a missing tile set → error message displayed

### Error Placeholder

- [ ] Paint with incomplete tile set → magenta box appears for missing configs
- [ ] Every missing config is visually obvious (not silently substituted)
