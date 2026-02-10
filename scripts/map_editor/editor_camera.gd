class_name EditorCamera
extends Node3D
## Camera rig for the map editor. Attached to CameraPivot.
## Handles WASD/arrow panning on XZ and mouse-wheel zoom.
## See research.md R-005 for rationale.

@export var pan_speed: float = 320.0
@export var zoom_speed: float = 2.0
@export var zoom_min: float = 80.0
@export var zoom_max: float = 640.0
@export var camera_pitch_deg: float = -35.0

var _camera: Camera3D
var _camera_arm: Node3D


func _ready() -> void:
	_camera_arm = get_child(0) as Node3D
	assert(_camera_arm != null, "EditorCamera: CameraArm child not found")

	_camera_arm.rotation_degrees.x = camera_pitch_deg

	_camera = _camera_arm.get_child(0) as Camera3D
	assert(_camera != null, "EditorCamera: Camera3D grandchild not found")

	_camera.position.z = (zoom_min + zoom_max) / 2.0


func _process(delta: float) -> void:
	var direction: Vector2 = Vector2.ZERO

	if Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A):
		direction.x -= 1.0
	if Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D):
		direction.x += 1.0
	if Input.is_action_pressed("ui_up") or Input.is_key_pressed(KEY_W):
		direction.y -= 1.0
	if Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S):
		direction.y += 1.0

	if direction != Vector2.ZERO:
		pan(direction.normalized(), delta)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				zoom(-zoom_speed)
				get_viewport().set_input_as_handled()
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				zoom(zoom_speed)
				get_viewport().set_input_as_handled()


func pan(direction: Vector2, delta: float) -> void:
	var offset: Vector3 = Vector3(direction.x, 0.0, direction.y) * pan_speed * delta
	position += offset


func zoom(amount: float) -> void:
	var new_z: float = clampf(_camera.position.z + amount, zoom_min, zoom_max)
	_camera.position.z = new_z
