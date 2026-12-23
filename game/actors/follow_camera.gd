class_name FollowCamera
extends Node3D
## Third-person camera: follows a target from above and behind, and swings
## round it with Q and E, the right stick, or by dragging with the right mouse
## button.

## How fast the camera comes round behind the temp when it drifts
## (`Handling.drift`), and how long it is left alone before it starts.
const DRIFT: float = 0.9
const DRIFT_AFTER: float = 1.2

@export var target: Node3D
@export var distance: float = 5.4
@export var pitch_degrees: float = -24.0
@export var look_height: float = 0.75
@export var follow_speed: float = 6.0
@export var turn_degrees_per_second: float = 110.0

var yaw: float = 0.0

var _camera: Camera3D
var _pull: Tween
var _shake: float = 0.0
var _shake_size: float = 0.0
var _left_alone: float = 0.0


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
	var turn: float = Input.get_axis(&"camera_left", &"camera_right")
	_left_alone = 0.0 if absf(turn) > 0.05 else _left_alone + delta
	yaw -= turn * deg_to_rad(turn_degrees_per_second) * delta
	if Handling.drift and _left_alone > DRIFT_AFTER:
		yaw += drift_towards(delta)
	rotation = Vector3(deg_to_rad(pitch_degrees), yaw, 0.0)
	if target:
		var goal: Vector3 = target.global_position + Vector3.UP * look_height
		global_position = global_position.lerp(goal, 1.0 - exp(-follow_speed * delta))
	_shake = maxf(_shake - delta, 0.0)
	var tremble: float = _shake_size * minf(_shake, 1.0)
	_camera.h_offset = randf_range(-tremble, tremble)
	_camera.v_offset = randf_range(-tremble, tremble)


## How far to turn in this frame to come round behind the way the target is
## going. Nothing when it is coming towards the camera, standing, or steered
## by a script, which counts on the camera staying put.
func drift_towards(delta: float) -> float:
	var hero: Hero = target as Hero
	if hero == null or hero.autopilot.is_valid():
		return 0.0
	var going: Vector2 = Vector2(hero.velocity.x, hero.velocity.z)
	if going.length() < 0.6:
		return 0.0
	var off: float = angle_difference(yaw, atan2(-going.x, -going.y))
	if absf(off) > deg_to_rad(120.0):
		return 0.0
	return off * minf(DRIFT * delta * going.length() / Hero.RUN_SPEED, 1.0)


## Draws back by `extra` metres to take in more of the room, holds, and
## comes in again: for a moment worth looking at.
func pull_back(extra: float, hold: float) -> void:
	if _pull:
		_pull.kill()
	_pull = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pull.tween_property(_camera, "position:z", distance + extra, 0.7)
	_pull.tween_interval(hold)
	_pull.tween_property(_camera, "position:z", distance, 1.1)


## Trembles for `seconds`, by up to `metres` on screen, dying away at the end.
func shake(seconds: float, metres: float = 0.012) -> void:
	_shake = seconds
	_shake_size = metres


## How far back the camera is now, in metres.
func drawn_back() -> float:
	return _camera.position.z


func _unhandled_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion and motion.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		yaw -= motion.relative.x * 0.006
		_left_alone = 0.0
