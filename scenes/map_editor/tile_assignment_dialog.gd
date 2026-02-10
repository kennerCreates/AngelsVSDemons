extends AcceptDialog
## Visual assignment UI for mapping imported meshes to configuration slots.
## See contracts/editor-api.md TileAssignmentDialog.

signal assignment_confirmed(tile_set: TileSetResource)
signal assignment_cancelled

var _tile_set: TileSetResource
var _meshes: Array[Dictionary] = []  # [{name: String, mesh: Mesh}]
var _slot_buttons: Dictionary = {}  # int (canonical bitmask) → Button
var _mesh_buttons: Array[Button] = []
var _selected_mesh_name: String = ""
var _name_edit: LineEdit
var _mesh_list: VBoxContainer
var _slot_grid: GridContainer
var _warning_label: Label
var _preview_rect: TextureRect
var _thumbnail_cache: Dictionary = {} # String (mesh name) → Texture2D

# Human-readable labels for the 15 canonical bitmask shapes.
const SHAPE_LABELS: Dictionary = {
	0: "Isolated",
	64: "End Cap (S)",
	66: "Straight (N-S)",
	72: "Outer Corner (S-W)",
	104: "Inner Corner (S-SW-W)",
	88: "T-Junction (E-W-S)",
	216: "T-Junction + SE Corner",
	120: "T-Junction + SW Corner",
	248: "T-Junction + 2 Corners",
	90: "Cross Bare",
	94: "Cross + NE Corner",
	222: "Cross + NE & SE Corners",
	126: "Cross + NE & SW Corners",
	254: "Cross + 3 Corners",
	255: "Full",
}

# ASCII art diagrams for connectivity (Blender orientation: Up=+Y, Right=+X).
const ASCII_DIAGRAMS: Dictionary = {
	0: "· · ·\n· O ·\n· · ·",
	64: "· · ·\n· O ·\n· ■ ·",
	66: "· ■ ·\n· O ·\n· ■ ·",
	72: "· · ·\n■ O ·\n· ■ ·",
	104: "· · ·\n■ O ·\n■ ■ ·",
	88: "· · ·\n■ O ■\n· ■ ·",
	216: "· · ·\n■ O ■\n· ■ ■",
	120: "· · ·\n■ O ■\n■ ■ ·",
	248: "· · ·\n■ O ■\n■ ■ ■",
	90: "· ■ ·\n■ O ■\n· ■ ·",
	94: "· ■ ■\n■ O ■\n· ■ ·",
	222: "· ■ ■\n■ O ■\n· ■ ■",
	126: "· ■ ■\n■ O ■\n■ ■ ·",
	254: "· ■ ■\n■ O ■\n■ ■ ■",
	255: "■ ■ ■\n■ O ■\n■ ■ ■",
}


func _ready() -> void:
	title = "Assign Tile Meshes to Configuration Slots"
	size = Vector2i(900, 600)
	get_ok_button().text = "Confirm"
	add_cancel_button("Cancel")

	# Main layout: VBox with name field, then HSplit with mesh list + slot grid.
	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vbox.add_theme_constant_override("separation", 8)
	add_child(root_vbox)

	# Tile set name field.
	var name_hbox: HBoxContainer = HBoxContainer.new()
	root_vbox.add_child(name_hbox)
	var name_label: Label = Label.new()
	name_label.text = "Tile Set Name: "
	name_hbox.add_child(name_label)
	_name_edit = LineEdit.new()
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_hbox.add_child(_name_edit)

	# Split: mesh list on left, slot grid on right.
	var hsplit: HSplitContainer = HSplitContainer.new()
	hsplit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(hsplit)

	# Left panel: imported meshes.
	var left_vbox: VBoxContainer = VBoxContainer.new()
	left_vbox.custom_minimum_size = Vector2(250, 0)
	hsplit.add_child(left_vbox)
	
	# Preview area (T006).
	_preview_rect = TextureRect.new()
	_preview_rect.custom_minimum_size = Vector2(250, 250)
	_preview_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	left_vbox.add_child(_preview_rect)

	var mesh_header: Label = Label.new()
	mesh_header.text = "Imported Meshes (click to select):"
	left_vbox.add_child(mesh_header)

	var mesh_scroll: ScrollContainer = ScrollContainer.new()
	mesh_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vbox.add_child(mesh_scroll)
	_mesh_list = VBoxContainer.new()
	_mesh_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mesh_scroll.add_child(_mesh_list)

	# Right panel: 47 config slots (shown as 15 canonical shapes).
	var right_vbox: VBoxContainer = VBoxContainer.new()
	right_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hsplit.add_child(right_vbox)
	var slot_header: Label = Label.new()
	slot_header.text = "Configuration Slots (click to assign selected mesh):"
	right_vbox.add_child(slot_header)

	var slot_scroll: ScrollContainer = ScrollContainer.new()
	slot_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vbox.add_child(slot_scroll)
	_slot_grid = GridContainer.new()
	_slot_grid.columns = 3
	_slot_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slot_grid.add_theme_constant_override("h_separation", 6)
	_slot_grid.add_theme_constant_override("v_separation", 6)
	slot_scroll.add_child(_slot_grid)

	# Warning label at bottom.
	_warning_label = Label.new()
	_warning_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_warning_label.add_theme_color_override("font_color", Color.YELLOW)
	root_vbox.add_child(_warning_label)

	confirmed.connect(_on_confirmed)
	canceled.connect(_on_cancelled)


func open(meshes: Array[Dictionary], tile_set: TileSetResource, default_name: String) -> void:
	_tile_set = tile_set
	_meshes = meshes
	_selected_mesh_name = ""
	_name_edit.text = default_name

	_populate_mesh_list()
	_populate_slot_grid()

	popup_centered()


func _populate_mesh_list() -> void:
	# Clear existing.
	for child: Node in _mesh_list.get_children():
		child.queue_free()
	_mesh_buttons.clear()

	for entry: Dictionary in _meshes:
		var mesh_name: String = entry["name"] as String
		var btn: Button = Button.new()
		btn.text = mesh_name
		btn.toggle_mode = true
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_on_mesh_selected.bind(mesh_name, btn))
		_mesh_list.add_child(btn)
		_mesh_buttons.append(btn)


func _populate_slot_grid() -> void:
	# Clear existing.
	for child: Node in _slot_grid.get_children():
		child.queue_free()
	_slot_buttons.clear()

	for canonical: int in AutoTiler.CANONICAL_BITMASKS:
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(200, 100)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_on_slot_clicked.bind(canonical))

		var vbox := VBoxContainer.new()
		vbox.name = "VBox"
		vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		btn.add_child(vbox)

		var diagram_label := Label.new()
		diagram_label.name = "Diagram"
		diagram_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		diagram_label.add_theme_font_override("font", ThemeDB.get_fallback_font()) # Monospace usually
		diagram_label.add_theme_font_size_override("font_size", 12)
		vbox.add_child(diagram_label)

		var name_label := Label.new()
		name_label.name = "SlotName"
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD
		vbox.add_child(name_label)

		_update_slot_button_text(btn, canonical)
		_slot_buttons[canonical] = btn
		_slot_grid.add_child(btn)


func _update_slot_button_text(btn: Button, canonical: int) -> void:
	var diagram_label: Label = btn.get_node("VBox/Diagram") as Label
	var name_label: Label = btn.get_node("VBox/SlotName") as Label
	
	diagram_label.text = ASCII_DIAGRAMS.get(canonical, "")
	
	var label: String = SHAPE_LABELS.get(canonical, "Bitmask %d" % canonical)
	if _tile_set.assignments.has(canonical):
		name_label.text = "%s\n→ %s" % [label, _tile_set.assignments[canonical]]
		btn.modulate = Color.WHITE
	else:
		name_label.text = "%s\n(unassigned)" % label
		btn.modulate = Color(1.0, 0.6, 0.6)  # Reddish tint for missing.


func _on_mesh_selected(mesh_name: String, btn: Button) -> void:
	_selected_mesh_name = mesh_name
	# Deselect all other mesh buttons.
	for other: Button in _mesh_buttons:
		if other != btn:
			other.button_pressed = false
	btn.button_pressed = true
	
	# Update preview (T007, T008).
	if _thumbnail_cache.has(mesh_name):
		_preview_rect.texture = _thumbnail_cache[mesh_name]
	else:
		var mesh: ArrayMesh = null
		for entry: Dictionary in _meshes:
			if entry["name"] == mesh_name:
				mesh = entry["mesh"] as ArrayMesh
				break
		
		if mesh:
			var tex := ThumbnailGenerator.generate_thumbnail(mesh)
			if tex:
				_thumbnail_cache[mesh_name] = tex
				_preview_rect.texture = tex
			else:
				_preview_rect.texture = null # Fallback to empty
		else:
			_preview_rect.texture = null


func _on_slot_clicked(canonical: int) -> void:
	if _selected_mesh_name.is_empty():
		return
	_tile_set.assign_mesh(canonical, _selected_mesh_name)
	if _slot_buttons.has(canonical):
		_update_slot_button_text(_slot_buttons[canonical], canonical)


func _on_confirmed() -> void:
	var ts_name: String = _name_edit.text.strip_edges()
	if ts_name.is_empty():
		push_error("TileAssignmentDialog: Tile set name cannot be empty")
		return
	_tile_set.tile_set_name = ts_name
	assignment_confirmed.emit(_tile_set)


func _on_cancelled() -> void:
	assignment_cancelled.emit()
