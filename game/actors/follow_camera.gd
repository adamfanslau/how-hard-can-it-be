class_name FollowCamera
extends Node3D
## Third-person camera: follows a target from above and behind, and swings
## round it with Q and E, the right stick, or by dragging with the right mouse
## button.

@export var target: Node3D
@export var distance: float = 5.4
@export var pitch_degrees: float = -24.0
@export var look_height: float = 0.75
@export var follow_speed: float = 6.0
@export var turn_degrees_per_second: float = 110.0

var yaw: float = 0.0

var _camera: Camera3D


func _ready() -> void:
	Controls.ensure()
	_camera = Camera3D.new()
	_camera.fov = 38.0
	_camera.position = Vector3(0.0, 0.0, distance)
	add_child(_camera)
	_camera.make_current()
	if target:
		global_position = target.global_position + Vector3.UP * look_height
	rotation = Vector3(deg_to_rad(pitch_degrees), yaw, 0.0)


func _process(delta: float) -> void:
	yaw -= (
		Input.get_axis(&"camera_left", &"camera_right")
		* deg_to_rad(turn_degrees_per_second)
		* delta
	)
	rotation = Vector3(deg_to_rad(pitch_degrees), yaw, 0.0)
	if target:
		var goal: Vector3 = target.global_position + Vector3.UP * look_height
		global_position = global_position.lerp(goal, 1.0 - exp(-follow_speed * delta))


func _unhandled_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion and motion.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		yaw -= motion.relative.x * 0.006
