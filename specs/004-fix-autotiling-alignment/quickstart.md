# Quickstart: Verifying Autotiling Alignment

## 1. Environment Setup
- Open Godot 4.6.
- Run the Map Editor scene (`F5`).

## 2. Modeling Verification (Blender)
- Create a simple "End Cap" mesh.
- Place the "open" end facing the **-Y axis** (Artist View).
- Set the origin to **Bottom-Center**.
- Export as `.res` (ArrayMesh).

## 3. Editor Verification
- **Import**: Select the folder containing your new `.res` files.
- **Assign**: In the Assignment Dialog, ensure your mesh is assigned to the "End Cap (S)" slot.
- **Paint**:
    - Paint a single tile. It should appear as an isolated block (or error if no isolated mesh).
    - Paint a neighbor to the **South**. The first tile should transition to an **End Cap (S)** facing the new neighbor.
    - Verify that the connection is seamless and at the correct height (`Y=0`).

## 4. Diagnostic Checklist
- [ ] Meshes meet at seams with no visible gaps.
- [ ] Rotation is correct (meshes don't appear tilted or flipped).
- [ ] No "magenta" error boxes appear for valid connections.
- [ ] Painting at the grid edge works correctly.
