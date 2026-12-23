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
const LOOPING: Array[StringName] = [
	&"Idle",
	&"Walk",
	&"Run",
	&"Fall",
	&"Push",
	&"Carry",
	&"Idle_b",
	&"Walk_b",
	&"Run_b",
	&"Fall_b",
	&"Push_b",
	&"Carry_b",
	&"CarryIdle_b"
]
## A clip borrowed from the animation library is named after the hand-keyed
## one it stands in for, with this on the end. Only the lively temp uses them.
const BORROWED: String = "_b"

## Speeds the Walk and Run clips were animated for, in metres a second. The
## clips are played faster or slower to match the real speed, so feet do not slide.
const WALK_SPEED: float = 1.0
const RUN_SPEED: float = 2.6
## The same for the borrowed Walk and Run, which take longer strides more slowly.
const WALK_SPEED_BORROWED: float = 0.5
const RUN_SPEED_BORROWED: float = 1.25
## How fast the borrowed clip of using something is played, and the clips of
## leaving the floor and coming back to it.
const USE_PACE: float = 1.7
const JUMP_PACE: float = 1.6
const CARRY_SPEED: float = 1.8
const PUSH_SPEED: float = 1.0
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
## How far the hero goes between two footstep sounds, in metres.
const STRIDE: float = 0.62
## Must match the capsule in hero.tscn.
const RADIUS: float = 0.24
## Where a carried thing sits: in front of the belly.
const HANDS: Vector3 = Vector3(0.0, 0.4, 0.36)
## The reaction bubble that goes with an expression, when an emote shows one.
const BUBBLES: Dictionary = {
	&"Puzzled": &"question",
	&"Surprised": &"exclaim",
	&"Oops": &"oops",
	&"Happy": &"ha",
}
const BUBBLE_SPRITES: String = "res://assets/sprites/bubbles/%s.svg"
const STILL: Dictionary = {"move": Vector2.ZERO, "jump": false, "walk": false, "interact": false}

## The livelier movement chosen at Gate A (A-B): borrowed clips and a body
## that reacts. `-- --moves=a` after the scene shows the hand-keyed movement
## it replaced.
static var lively: bool = not OS.get_cmdline_user_args().has("--moves=a")

@export_enum("man", "woman") var build: String = "man"

## When set, the hero is steered by this instead of the player: used for demos
## and tests. It returns {"move": Vector2, "jump": bool, "walk": bool, "interact": bool}.
var autopilot: Callable

## While set, the player's keys do nothing, because a card is on screen.
## Keys still held when it is cleared do not count as fresh presses.
var input_locked: bool = false:
	set = set_input_locked

var face: HeroFace
## What the hero is holding, if anything.
var carrying: Carryable
## The thing in reach that the interact key would use, if any.
var focus: Interactable

var _model: Node3D
var _motion: HeroMotion
var _player: AnimationPlayer
var _busy: StringName = &""  # a play-once clip that is running: an emote or Land
var _coyote: float = 0.0
var _buffer: float = 0.0
var _air_time: float = 0.0
var _fall_speed: float = 0.0
var _stride: float = 0.0
var _jump_held: bool = false
var _use_held: bool = false
var _hands: Node3D
var _push_crate: Crate
var _push_direction: Vector3 = Vector3.ZERO
var _bubble: Sprite3D
var _bubble_tween: Tween


func _ready() -> void:
	Controls.ensure()
	add_to_group(&"heavy")
	_hands = Node3D.new()
	_hands.position = HANDS
	add_child(_hands)
	_bubble = Sprite3D.new()
	_bubble.position = Vector3(0.0, 1.25, 0.0)
	_bubble.offset = Vector2(108.0, 52.0)  # in the sprite's pixels: right of the head and up
	_bubble.pixel_size = 0.0036
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.shaded = false
	_bubble.no_depth_test = true
	_bubble.render_priority = 10
	_bubble.hide()
	add_child(_bubble)
	set_build(build)


func set_input_locked(value: bool) -> void:
	input_locked = value
	if not value:
		_use_held = true
		_jump_held = true


## Swaps the model: "man" or "woman".
func set_build(wanted: String) -> void:
	if not MODELS.has(wanted):
		return
	build = wanted
	if _model:
		_model.queue_free()
	_model = (load(MODELS[build]) as PackedScene).instantiate()
	if lively:
		if _motion == null:
			_motion = HeroMotion.new()
			add_child(_motion)
		_motion.attach(_model)
	else:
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
	_player.play(_clip(&"Idle"))


## Plays a clip once with an expression, standing still: Shrug, Celebrate, Fail ...
## Returns false if the hero is in the air or already busy.
func emote(clip: StringName, expression: StringName = HeroFace.NEUTRAL) -> bool:
	var free: bool = _busy == &"" or _busy == &"Use"
	if not is_on_floor() or not free or not _player.has_animation(clip):
		return false
	_busy = clip
	_player.speed_scale = 1.0
	_player.play(_clip(clip), 0.15)
	face.show_expression(expression)
	if BUBBLES.has(expression):
		bubble(BUBBLES[expression])
	return true


## Pops a reaction bubble beside the head for a moment: question, exclaim,
## ha, dots, idea or oops (the sprites in assets/sprites/bubbles).
func bubble(kind: StringName, seconds: float = 1.5) -> void:
	var path: String = BUBBLE_SPRITES % kind
	if not ResourceLoader.exists(path):
		return
	_bubble.texture = load(path)
	Sfx.play(&"bubble")
	if _bubble_tween:
		_bubble_tween.kill()
	_bubble.scale = Vector3.ONE * 0.3
	_bubble.show()
	_bubble_tween = create_tween()
	var pop: PropertyTweener = _bubble_tween.tween_property(_bubble, "scale", Vector3.ONE, 0.2)
	pop.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_bubble_tween.tween_interval(seconds)
	_bubble_tween.tween_property(_bubble, "scale", Vector3.ONE * 0.05, 0.1)
	_bubble_tween.tween_callback(_bubble.hide)


## The bubble on show, or &"" when there is none.
func bubble_shown() -> StringName:
	if not _bubble.visible or _bubble.texture == null:
		return &""
	return StringName(_bubble.texture.resource_path.get_file().get_basename())


func is_busy() -> bool:
	return _busy != &""


## Turns to face a point straight away.
func look_towards(point: Vector3) -> void:
	var offset: Vector3 = point - global_position
	if Vector2(offset.x, offset.z).length() > 0.05:
		rotation.y = atan2(offset.x, offset.z)


## `quiet` leaves out the sound, for when what it is taken from makes its own.
func pick_up(item: Carryable, quiet: bool = false) -> void:
	if carrying:
		return
	if not quiet:
		Sfx.play(&"pick_up")
	carrying = item
	item.enabled = false
	item.reparent(_hands, false)
	item.transform = Transform3D.IDENTITY


## Puts the carried thing on the floor just in front, or at the hero's feet
## if something is in the way there.
func put_down() -> void:
	if carrying == null:
		return
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var chest: Vector3 = global_position + Vector3.UP * 0.4
	var spot: Vector3 = global_position + global_basis.z * 0.55
	var reach: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		chest, spot + Vector3.UP * 0.4
	)
	reach.exclude = [get_rid()]
	if not space.intersect_ray(reach).is_empty():
		spot = global_position
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		spot + Vector3.UP * 0.6, spot + Vector3.DOWN * 6.0
	)
	ray.exclude = [get_rid()]
	var hit: Dictionary = space.intersect_ray(ray)
	# Not onto something that moves, such as a crate: it would be left in the air.
	if hit.get("collider") is CharacterBody3D:
		return
	var item: Carryable = take_carried()
	item.reparent(get_parent(), false)
	item.global_transform = Transform3D(Basis.IDENTITY, hit.get("position", spot))
	item.enabled = true
	Sfx.play(&"put_down")


## Hands over the carried thing, for a socket to take. Null if there is none.
func take_carried() -> Carryable:
	var item: Carryable = carrying
	carrying = null
	return item


## The clip that is playing, by the name of the hand-keyed clip it is or
## stands in for.
func current_clip() -> StringName:
	return StringName(String(_player.current_animation).trim_suffix(BORROWED))


func _physics_process(delta: float) -> void:
	var input: Dictionary = _read_input()
	var emoting: bool = _busy != &"" and _busy != &"Land" and _busy != &"Use"
	var direction: Vector3 = Vector3.ZERO
	if not emoting:
		direction = _camera_relative(input.move)
	var pushing: bool = _keep_pushing(direction, delta)
	if pushing:
		direction = _push_direction

	var top_speed: float = WALK_SPEED if input.walk else RUN_SPEED
	if pushing:
		top_speed = PUSH_SPEED
	elif carrying:
		top_speed = minf(top_speed, CARRY_SPEED)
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
		Sfx.play(&"jump", 0.0, 0.04)
		_buffer = 0.0
		_coyote = 0.0
		_busy = &""
		_player.speed_scale = JUMP_PACE if lively else 1.0
		_player.play(_clip(&"Jump"), 0.05)
		if _motion:
			_motion.jumped()
	elif not is_on_floor():
		var rising_without_jump: bool = velocity.y > 0.0 and not input.jump
		velocity.y -= GRAVITY * (SHORT_HOP_GRAVITY if rising_without_jump else 1.0) * delta

	var was_on_floor: bool = is_on_floor()
	if not was_on_floor:
		_fall_speed = maxf(_fall_speed, -velocity.y)
	move_and_slide()
	_footsteps(flat.length() * delta)
	if not pushing:
		_look_for_crate(direction)

	if direction.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), TURN_SPEED * delta)
	focus = null if emoting else _nearest_usable()
	var use: bool = input.get("interact", false)
	if use and not _use_held and not emoting:
		if focus:
			focus.interact(self)
			_reach()
		elif carrying and is_on_floor():
			put_down()
		elif not carrying:
			bubble(&"question", 0.8)
	_use_held = use
	if _motion:
		_motion.move(delta, velocity, rotation.y, is_on_floor(), focus)
	_animate(delta, flat.length(), is_on_floor() and not was_on_floor, pushing)


## A footstep sound for every stride walked on the floor.
func _footsteps(walked: float) -> void:
	if not is_on_floor():
		_stride = STRIDE * 0.5
		return
	_stride += walked
	if _stride >= STRIDE:
		_stride = 0.0
		Sfx.play(StringName("step_%d" % randi_range(1, 3)), 0.0, 0.06)
		if _motion:
			_motion.stepped(Vector2(velocity.x, velocity.z).length())


## Carries on pushing the crate the hero is leaning on, moving it ahead of the
## hero. Returns false when the hero has let go.
func _keep_pushing(direction: Vector3, delta: float) -> bool:
	if _push_crate == null:
		return false
	if (
		not is_on_floor()
		or direction.dot(_push_direction) < 0.6
		or not _push_crate.is_pushed_from(global_position, _push_direction, RADIUS)
	):
		_push_crate = null
		return false
	_push_crate.push(_push_direction * PUSH_SPEED * delta)
	return true


## Starts a push if the hero has just walked squarely into the side of a crate.
func _look_for_crate(direction: Vector3) -> void:
	if not is_on_floor() or direction.length() < 0.5:
		return
	for index: int in get_slide_collision_count():
		var collision: KinematicCollision3D = get_slide_collision(index)
		var crate: Crate = collision.get_collider() as Crate
		var into: Vector3 = -collision.get_normal()
		if crate == null or absf(into.y) > 0.3 or direction.dot(into) < 0.7:
			continue
		_push_crate = crate
		_push_direction = (
			Vector3(signf(into.x), 0.0, 0.0)
			if absf(into.x) > absf(into.z)
			else Vector3(0.0, 0.0, signf(into.z))
		)
		return


func _nearest_usable() -> Interactable:
	var best: Interactable = null
	var best_distance: float = INF
	for node: Node in get_tree().get_nodes_in_group(&"interactable"):
		var candidate: Interactable = node as Interactable
		if candidate == null or not candidate.can_interact(self):
			continue
		var offset: Vector3 = candidate.global_position - global_position
		var distance: float = Vector2(offset.x, offset.z).length()
		if distance < minf(candidate.reach, best_distance) and absf(offset.y) < 0.7:
			best = candidate
			best_distance = distance
	return best


func _animate(delta: float, speed: float, just_landed: bool, pushing: bool) -> void:
	if just_landed:
		landed.emit()
		Sfx.play(&"land", 0.0 if _fall_speed > HARD_LANDING else -9.0, 0.05)
		if _motion:
			_motion.landed(_fall_speed)
		if _fall_speed > HARD_LANDING and speed <= WALK_SPEED * 1.25:
			_busy = &"Land"
			_player.speed_scale = JUMP_PACE if lively else 1.0
			_player.play(_clip(&"Land"), 0.05)
		_fall_speed = 0.0
	_air_time = 0.0 if is_on_floor() else _air_time + delta

	if (_busy == &"Land" or _busy == &"Use") and speed > WALK_SPEED * 1.25:
		_busy = &""
	if _busy != &"":
		return
	_player.speed_scale = 1.0
	if not is_on_floor():
		if _player.current_animation == _clip(&"Jump") and velocity.y > 0.0:
			_player.speed_scale = JUMP_PACE if lively else 1.0
			return
		if _air_time > FALL_DELAY:
			_play(&"Fall", 0.2)
			if _air_time > 0.6:
				face.show_expression(&"Worried")
	elif pushing:
		_play(&"Push", 0.15)
		if lively:
			_player.speed_scale = PUSH_SPEED / WALK_SPEED_BORROWED
		_show(&"Determined")
	elif carrying and lively and speed < 0.15:
		_play(&"CarryIdle", 0.2)
		_show(HeroFace.NEUTRAL)
	elif carrying:
		_play(&"Carry", 0.15)
		_player.speed_scale = speed / (WALK_SPEED_BORROWED if lively else WALK_SPEED)
		_show(HeroFace.NEUTRAL)
	elif speed < 0.15:
		_play(&"Idle", 0.2)
		_show(HeroFace.NEUTRAL)
	elif speed <= WALK_SPEED * 1.25:
		_play(&"Walk", 0.15)
		_player.speed_scale = speed / (WALK_SPEED_BORROWED if lively else WALK_SPEED)
		_show(HeroFace.NEUTRAL)
	else:
		_play(&"Run", 0.15)
		_player.speed_scale = speed / (RUN_SPEED_BORROWED if lively else RUN_SPEED)
		_show(HeroFace.NEUTRAL)


func _play(clip: StringName, blend: float) -> void:
	var wanted: StringName = _clip(clip)
	if _player.current_animation != wanted:
		_player.play(wanted, blend * 1.6 if lively else blend)


## The clip to play for `clip`: the borrowed one when the temp is lively and
## there is one, or the hand-keyed one.
func _clip(clip: StringName) -> StringName:
	var borrowed: StringName = StringName(String(clip) + BORROWED)
	return borrowed if lively and _player.has_animation(borrowed) else clip


## The lively temp reaches out to what it uses. Walking on cuts it short.
func _reach() -> void:
	if not lively or not is_on_floor() or _busy != &"" or carrying:
		return
	if not _player.has_animation(&"Use" + BORROWED):
		return
	_busy = &"Use"
	_player.speed_scale = USE_PACE
	_player.play(&"Use" + BORROWED, 0.1)


func _show(expression: StringName) -> void:
	if face.expression != expression:
		face.show_expression(expression)


func _on_clip_finished(clip: StringName) -> void:
	if String(clip).trim_suffix(BORROWED) == String(_busy):
		_busy = &""


func _read_input() -> Dictionary:
	if autopilot.is_valid():
		return autopilot.call()
	if input_locked:
		return STILL
	return {
		"move": Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back"),
		"jump": Input.is_action_pressed(&"jump"),
		"walk": Input.is_action_pressed(&"walk"),
		"interact": Input.is_action_pressed(&"interact"),
	}


## Turns stick input into a direction on the floor, relative to the camera:
## up on the stick is away from the camera.
func _camera_relative(move: Vector2) -> Vector3:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var yaw: float = camera.global_rotation.y if camera else 0.0
	return Vector3(move.x, 0.0, move.y).rotated(Vector3.UP, yaw).limit_length(1.0)
