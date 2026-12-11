class_name Hero
extends CharacterBody3D
## The player's character: moves, jumps, and picks the animation and expression
## that fit what it is doing. The same scene serves the man and the woman.

signal landed

const MODELS: Dictionary = {
	"man": "res://assets/models/characters/hero_man.glb",
	"woman": "res://assets/models/characters/hero_woman.glb",
}
## Clips that repeat; the rest play once. Must match LOOPS in art/blender/lib/moves.py.
const LOOPING: Array[StringName] = [&"Idle", &"Walk", &"Run", &"Fall", &"Push", &"Carry"]

## Speeds the Walk and Run clips were animated for, in metres a second. The
## clips are played faster or slower to match the real speed, so feet do not slide.
const WALK_SPEED: float = 1.0
const RUN_SPEED: float = 2.6
const ACCELERATION: float = 18.0
const AIR_CONTROL: float = 0.6
const TURN_SPEED: float = 12.0
const GRAVITY: float = 22.0
const JUMP_SPEED: float = 5.8
## Letting go of jump early makes gravity this much stronger on the way up.
const SHORT_HOP_GRAVITY: float = 2.4
## A jump still works this long after walking off an edge ...
const COYOTE_TIME: float = 0.1
## ... and this long before touching the floor.
const JUMP_BUFFER: float = 0.12
## Time in the air before the Fall clip starts, so small steps do not trigger it.
const FALL_DELAY: float = 0.12
const HARD_LANDING: float = 5.0

@export_enum("man", "woman") var build: String = "man"

## When set, the hero is steered by this instead of the player: used for demos
## and tests. It returns {"move": Vector2, "jump": bool, "walk": bool}.
var autopilot: Callable

var face: HeroFace

var _model: Node3D
var _player: AnimationPlayer
var _busy: StringName = &""  # a play-once clip that is running: an emote or Land
var _coyote: float = 0.0
var _buffer: float = 0.0
var _air_time: float = 0.0
var _fall_speed: float = 0.0
var _jump_held: bool = false


func _ready() -> void:
	Controls.ensure()
	set_build(build)


## Swaps the model: "man" or "woman".
func set_build(wanted: String) -> void:
	if not MODELS.has(wanted):
		return
	build = wanted
	if _model:
		_model.queue_free()
	_model = (load(MODELS[build]) as PackedScene).instantiate()
	add_child(_model)
	ToonLook.apply(_model, ToonLook.OUTLINE_HERO)
	_player = _model.find_children("*", "AnimationPlayer", true, false)[0]
	for clip: StringName in LOOPING:
		if _player.has_animation(clip):
			_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_player.animation_finished.connect(_on_clip_finished)
	face = HeroFace.new()
	_model.add_child(face)
	_busy = &""
	_player.play(&"Idle")


## Plays a clip once with an expression, standing still: Shrug, Celebrate, Fail ...
## Returns false if the hero is in the air or already busy.
func emote(clip: StringName, expression: StringName = HeroFace.NEUTRAL) -> bool:
	if not is_on_floor() or _busy != &"" or not _player.has_animation(clip):
		return false
	_busy = clip
	_player.play(clip, 0.15)
	face.show_expression(expression)
	return true


func is_busy() -> bool:
	return _busy != &""


func current_clip() -> StringName:
	return _player.current_animation


func _physics_process(delta: float) -> void:
	var input: Dictionary = _read_input()
	var emoting: bool = _busy != &"" and _busy != &"Land"
	var direction: Vector3 = Vector3.ZERO
	if not emoting:
		direction = _camera_relative(input.move)

	var top_speed: float = WALK_SPEED if input.walk else RUN_SPEED
	var rate: float = ACCELERATION * (1.0 if is_on_floor() else AIR_CONTROL)
	var flat: Vector2 = Vector2(velocity.x, velocity.z).move_toward(
		Vector2(direction.x, direction.z) * top_speed, rate * delta
	)
	velocity.x = flat.x
	velocity.z = flat.y

	_coyote = COYOTE_TIME if is_on_floor() else _coyote - delta
	_buffer = JUMP_BUFFER if input.jump and not _jump_held else _buffer - delta
	_jump_held = input.jump
	if _buffer > 0.0 and _coyote > 0.0 and not emoting:
		velocity.y = JUMP_SPEED
		_buffer = 0.0
		_coyote = 0.0
		_busy = &""
		_player.play(&"Jump", 0.05)
	elif not is_on_floor():
		var rising_without_jump: bool = velocity.y > 0.0 and not input.jump
		velocity.y -= GRAVITY * (SHORT_HOP_GRAVITY if rising_without_jump else 1.0) * delta

	var was_on_floor: bool = is_on_floor()
	if not was_on_floor:
		_fall_speed = maxf(_fall_speed, -velocity.y)
	move_and_slide()

	if direction.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), TURN_SPEED * delta)
	_animate(delta, flat.length(), is_on_floor() and not was_on_floor)


func _animate(delta: float, speed: float, just_landed: bool) -> void:
	if just_landed:
		landed.emit()
		if _fall_speed > HARD_LANDING and speed <= WALK_SPEED * 1.25:
			_busy = &"Land"
			_player.play(&"Land", 0.05)
		_fall_speed = 0.0
	_air_time = 0.0 if is_on_floor() else _air_time + delta

	if _busy == &"Land" and speed > WALK_SPEED * 1.25:
		_busy = &""
	if _busy != &"":
		return
	_player.speed_scale = 1.0
	if not is_on_floor():
		if _player.current_animation == &"Jump" and velocity.y > 0.0:
			return
		if _air_time > FALL_DELAY:
			_play(&"Fall", 0.2)
			if _air_time > 0.6:
				face.show_expression(&"Worried")
	elif speed < 0.15:
		_play(&"Idle", 0.2)
		_show(HeroFace.NEUTRAL)
	elif speed <= WALK_SPEED * 1.25:
		_play(&"Walk", 0.15)
		_player.speed_scale = speed / WALK_SPEED
		_show(HeroFace.NEUTRAL)
	else:
		_play(&"Run", 0.15)
		_player.speed_scale = speed / RUN_SPEED
		_show(HeroFace.NEUTRAL)


func _play(clip: StringName, blend: float) -> void:
	if _player.current_animation != clip:
		_player.play(clip, blend)


func _show(expression: StringName) -> void:
	if face.expression != expression:
		face.show_expression(expression)


func _on_clip_finished(clip: StringName) -> void:
	if clip == _busy:
		_busy = &""


func _read_input() -> Dictionary:
	if autopilot.is_valid():
		return autopilot.call()
	return {
		"move": Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back"),
		"jump": Input.is_action_pressed(&"jump"),
		"walk": Input.is_action_pressed(&"walk"),
	}


## Turns stick input into a direction on the floor, relative to the camera:
## up on the stick is away from the camera.
func _camera_relative(move: Vector2) -> Vector3:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var yaw: float = camera.global_rotation.y if camera else 0.0
	return Vector3(move.x, 0.0, move.y).rotated(Vector3.UP, yaw).limit_length(1.0)
