# Quickstart: UI Visual Previews

## 1. Environment Setup
- Ensure the project is running in Godot 4.6.
- Run the Map Editor scene (`F5`).

## 2. Visual Verification
- **Open Import Menu**: Click "Import Tile Set" and select any folder of `.res` files.
- **Check ASCII Diagrams**:
    - Look at the right-hand "Configuration Slots" grid.
    - Each slot (e.g., "End Cap (S)") should now show a small 3x3 ASCII pattern above its label.
    - Verify that "Up" in the ASCII art matches the "Y Forward" direction of your Blender models.
- **Check Mesh Previews**:
    - Select a mesh name from the left-hand "Imported Meshes" list.
    - A 3D preview of that specific mesh should appear in the preview panel.
    - Scroll through the list and ensure the preview updates instantly for each selection.

## 3. Performance Check
- Select 5 different meshes in rapid succession. The preview should not lag or cause UI stutters.
