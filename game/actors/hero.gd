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
	&"CarryIdle_b",
	&"Pull_b",
	&"Hold_b"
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
const PULL_SPEED: float = 0.8
## The highest thing the hero pulls itself up onto, above the floor it last
## stood on (a crate), how far below the edge its feet may be when it takes
## hold, how long pulling up takes and how far onto the thing it ends up.
const CLIMB_HEIGHT: float = 0.65
const CLIMB_REACH: float = 0.5
const CLIMB_TIME: float = 0.45
const CLIMB_IN: float = 0.14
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
## How fast the floor under it is moving: a conveyor sets it every step.
var ride: Vector3 = Vector3.ZERO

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
var _grip: Crate  # the crate the hero has hold of
var _ground: float = 0.0  # how high the floor it last stood on is
var _climb_left: float = 0.0
var _climb_from: Vector3
var _climb_to: Vector3
var _mark: FocusMark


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
	_mark = FocusMark.new()
	_mark.hero = self
	add_child(_mark)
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


## The crate the hero has hold of, if any.
func gripping() -> Crate:
	return _grip


func is_climbing() -> bool:
	return _climb_left > 0.0


## What shows the player what would be used.
func mark() -> FocusMark:
	return _mark


## Takes hold of a crate from beside it, to push along `direction` and pull
## the other way. Moving sideways does nothing until the hero lets go.
func grip(crate: Crate, direction: Vector3) -> void:
	if carrying != null or not is_on_floor() or direction == Vector3.ZERO:
		return
	_grip = crate
	_push_crate = null
	_push_direction = direction
	var gap: float = crate.gap_from(global_position, direction, RADIUS)
	if gap > 0.02:
		move_and_collide(direction * (gap - 0.01))
	velocity = Vector3.ZERO
	_busy = &""
	Sfx.play(&"pick_up", -6.0)


func release() -> void:
	if _grip == null:
		return
	_grip = null
	_player.speed_scale = 1.0
	Sfx.play(&"put_down", -6.0)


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
	item.loose = false
	item.holder = self
	item.reparent(_hands, false)
	item.transform = Transform3D.IDENTITY


## Puts the carried thing on the floor just in front, or at the hero's feet
## if something is in the way there.
func put_down() -> void:
	if carrying == null:
		return
	var spot: Variant = drop_spot()
	if spot == null:
		return
	var item: Carryable = take_carried()
	item.reparent(get_parent(), false)
	item.global_transform = Transform3D(Basis.IDENTITY, spot as Vector3)
	item.enabled = true
	item.loose = true
	Sfx.play(&"put_down")


## Where a carried thing would be put down now, or null where it cannot be.
func drop_spot() -> Variant:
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
		return null
	return hit.get("position", spot)


## Hands over the carried thing, for a socket to take. Null if there is none.
func take_carried() -> Carryable:
	var item: Carryable = carrying
	carrying = null
	if item:
		item.holder = null
	return item


## The clip that is playing, by the name of the hand-keyed clip it is or
## stands in for.
func current_clip() -> StringName:
	return StringName(String(_player.current_animation).trim_suffix(BORROWED))


func _physics_process(delta: float) -> void:
	var input: Dictionary = _read_input()
	if _climb_left > 0.0:
		_pull_up(delta)
		return
	if _grip != null:
		_haul(input, delta)
		return
	if is_on_floor():
		_ground = global_position.y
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
	if carrying:
		velocity = carrying.restrain(self, velocity)
	velocity += ride
	move_and_slide()
	velocity -= ride
	ride = Vector3.ZERO
	_footsteps(flat.length() * delta)
	if not pushing:
		_look_for_crate(direction)
	if not emoting:
		_look_for_ledge(direction)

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


## With a crate in its hands the hero only goes along the line it took hold
## on: forward pushes, back pulls. The interact key or a jump lets go.
func _haul(input: Dictionary, delta: float) -> void:
	var along: float = _camera_relative(input.move).dot(_push_direction)
	var use: bool = input.get("interact", false)
	var lets_go: bool = (use and not _use_held) or (input.jump and not _jump_held)
	_use_held = use
	_jump_held = input.jump
	var holds: bool = _grip.is_pushed_from(global_position, _push_direction, RADIUS)
	if lets_go or not holds or not is_on_floor():
		release()
		return
	var speed: float = 0.0
	if along > 0.3:
		speed = PUSH_SPEED
	elif along < -0.3:
		speed = -PULL_SPEED
	var before: Vector3 = global_position
	if speed > 0.0:
		_grip.push(_push_direction * speed * delta)
	velocity = _push_direction * speed
	move_and_slide()
	if speed < 0.0:
		# The crate follows as far as the hero got.
		var gone: float = (global_position - before).dot(_push_direction)
		if gone < -0.0001:
			_grip.push(_push_direction * gone)
	var walked: float = (global_position - before).length()
	_footsteps(walked)
	rotation.y = lerp_angle(
		rotation.y, atan2(_push_direction.x, _push_direction.z), TURN_SPEED * delta
	)
	focus = _grip.grip
	if _motion:
		_motion.move(delta, velocity, rotation.y, true, null)
	_show(&"Determined")
	_busy = &""
	_player.speed_scale = 1.0
	if lively and speed == 0.0 and _player.has_animation(&"Hold" + BORROWED):
		_play(&"Hold", 0.15)
	elif lively and speed < 0.0 and _player.has_animation(&"Pull" + BORROWED):
		_play(&"Pull", 0.15)
		_player.speed_scale = PULL_SPEED / WALK_SPEED_BORROWED
	else:
		# The hand-keyed push, played backwards to pull and stopped to stand. A
		# stopped clip cannot be blended into, so it is cut to.
		_play(&"Push", 0.15 if speed != 0.0 else 0.0)
		var pace: float = PUSH_SPEED / WALK_SPEED_BORROWED if lively else 1.0
		_player.speed_scale = pace * speed / PUSH_SPEED


## Takes hold of a low ledge the hero is falling past with its feet not far
## below it, and has it pull itself up: a jump need not be exact.
func _look_for_ledge(direction: Vector3) -> void:
	if is_on_floor() or carrying != null or velocity.y > 1.0:
		return
	if direction.length() < 0.5 or not is_on_wall():
		return
	var into: Vector3 = -get_wall_normal()
	into.y = 0.0
	if into.length() < 0.7 or direction.dot(into.normalized()) < 0.6:
		return
	into = into.normalized()
	var over: Vector3 = global_position + into * (RADIUS + CLIMB_IN)
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		over + Vector3.UP * (CLIMB_REACH + 0.05), over + Vector3.DOWN * 0.05
	)
	ray.exclude = [get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or (hit["normal"] as Vector3).y < 0.9:
		return
	var top: Vector3 = hit["position"]
	if top.y - global_position.y < 0.06 or top.y > _ground + CLIMB_HEIGHT:
		return
	# Is there room to stand there?
	if test_move(Transform3D(global_basis, top + Vector3.UP * 0.03), Vector3.UP * 0.02):
		return
	_climb_from = global_position
	_climb_to = top + Vector3.UP * 0.01
	_climb_left = CLIMB_TIME
	velocity = Vector3.ZERO
	rotation.y = atan2(into.x, into.z)
	if _player.has_animation(&"Climb"):
		_busy = &"Climb"
		_player.speed_scale = _player.get_animation(&"Climb").length / CLIMB_TIME
		_player.play(&"Climb", 0.06)
	face.show_expression(&"Determined")


## Carries the hero up the side of the ledge and then onto it.
func _pull_up(delta: float) -> void:
	_climb_left -= delta
	var done: float = clampf(1.0 - _climb_left / CLIMB_TIME, 0.0, 1.0)
	var up: float = 1.0 - pow(1.0 - clampf(done / 0.65, 0.0, 1.0), 2.0)
	var onto: float = smoothstep(0.45, 1.0, done)
	var flat: Vector3 = _climb_from.lerp(_climb_to, onto)
	global_position = Vector3(flat.x, lerpf(_climb_from.y, _climb_to.y, up), flat.z)
	velocity = Vector3.ZERO
	if _motion:
		_motion.move(delta, Vector3.ZERO, rotation.y, true, null)
	if _climb_left <= 0.0:
		_fall_speed = 0.0
		_busy = &""
		_player.speed_scale = 1.0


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
	if not lively or not is_on_floor() or _busy != &"" or carrying or _grip:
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
