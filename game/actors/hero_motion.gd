class_name HeroMotion
extends Node3D
## The life in how the temp moves, on top of the clips: leaning into a run and
## banking in a turn, stretching in a jump and squashing on landing, the head
## turning to what could be used, a glance about when standing, dust at the
## feet. It sits between the hero and its model, so none of it changes where
## the hero is or what it bumps into.

## Leaning forward: radians at a full run, and for each m/s² of speeding up.
const LEAN_RUN: float = 0.09
const LEAN_PUSH: float = 0.012
const LEAN_MOST: float = 0.32
## Banking into a turn: radians for each rad/s of turning at 1 m/s.
const BANK: float = 0.03
const BANK_MOST: float = 0.3
## How quickly the lean follows, a second.
const EASE: float = 9.0
## Squash and stretch is a spring round 1, the model's own height.
const SPRING: float = 190.0
const DAMPING: float = 13.0
const JUMP_KICK: float = 3.4
const LAND_KICK: float = 0.6
const LAND_KICK_MOST: float = 4.6
## Stretch for each m/s of rising or falling.
const AIR_STRETCH: float = 0.014
## How far the head turns and nods to look at something, in radians.
const HEAD_TURN_MOST: float = 1.1
const HEAD_NOD_MOST: float = 0.45
const HEAD_EASE: float = 7.0
const HEAD_HEIGHT: float = 0.95
## Standing with nothing to look at, the temp glances about this often.
const GLANCE_EVERY: Vector2 = Vector2(2.2, 4.8)
const GLANCE_HOLD: float = 1.1
const DUST: Color = Color("f4f1ea")

var _head: HeadTurn
var _lean: Vector2 = Vector2.ZERO
var _last_flat: Vector3 = Vector3.ZERO
var _last_yaw: float = 0.0
var _stretch: float = 1.0
var _stretch_speed: float = 0.0
var _look: Vector2 = Vector2.ZERO
var _glance: Vector2 = Vector2.ZERO
var _glance_in: float = 3.0
var _glance_left: float = 0.0
var _step_dust: CPUParticles3D
var _land_dust: CPUParticles3D


## Turns the head after the clip has posed it.
class HeadTurn:
	extends SkeletonModifier3D
	var bone: int = -1
	## Radians: x to the temp's left, y down.
	var turn: Vector2 = Vector2.ZERO

	func _process_modification() -> void:
		var skeleton: Skeleton3D = get_skeleton()
		if skeleton == null or bone < 0:
			return
		var pose: Transform3D = skeleton.get_bone_global_pose(bone)
		var twist: Basis = Basis(Vector3.UP, turn.x) * Basis(Vector3.RIGHT, turn.y)
		skeleton.set_bone_global_pose(bone, Transform3D(twist * pose.basis, pose.origin))


func _ready() -> void:
	_step_dust = _dust(3, 0.38, 0.5)
	_land_dust = _dust(9, 0.5, 1.0)


## Takes the hero's model under it.
func attach(model: Node3D) -> void:
	add_child(model)
	_head = null
	var skeletons: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return
	var skeleton: Skeleton3D = skeletons[0]
	_head = HeadTurn.new()
	_head.bone = skeleton.find_bone("Head")
	skeleton.add_child(_head)


## Once a physics frame. `velocity` is the hero's, `yaw` where it faces, and
## `target` the thing worth looking at, if any.
func move(delta: float, velocity: Vector3, yaw: float, on_floor: bool, target: Node3D) -> void:
	var hero: Node3D = get_parent()
	var flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var ahead: Vector3 = hero.global_basis.z
	var speed: float = flat.length()
	var gain: float = (flat - _last_flat).dot(ahead) / maxf(delta, 0.001)
	var turning: float = angle_difference(_last_yaw, yaw) / maxf(delta, 0.001)
	_last_flat = flat
	_last_yaw = yaw
	var wanted: Vector2 = Vector2.ZERO
	if on_floor:
		wanted.x = clampf(
			LEAN_RUN * speed / Hero.RUN_SPEED + gain * LEAN_PUSH, -LEAN_MOST, LEAN_MOST
		)
		wanted.y = clampf(-turning * speed * BANK, -BANK_MOST, BANK_MOST)
	_lean = _lean.lerp(wanted, 1.0 - exp(-EASE * delta))
	rotation = Vector3(_lean.x, 0.0, _lean.y)

	var rest: float = 1.0 if on_floor else 1.0 + minf(absf(velocity.y) * AIR_STRETCH, 0.12)
	_stretch_speed += ((rest - _stretch) * SPRING - _stretch_speed * DAMPING) * delta
	_stretch = clampf(_stretch + _stretch_speed * delta, 0.72, 1.3)
	var wide: float = 1.0 / sqrt(_stretch)
	scale = Vector3(wide, _stretch, wide)

	_turn_head(delta, hero, target, on_floor and speed < 0.15)


func jumped() -> void:
	_stretch_speed += JUMP_KICK
	_puff(_step_dust)


func landed(fall_speed: float) -> void:
	_stretch_speed -= clampf(fall_speed * LAND_KICK, 1.2, LAND_KICK_MOST)
	_puff(_land_dust if fall_speed > 2.5 else _step_dust)


## A footstep at a run kicks up a little dust.
func stepped(speed: float) -> void:
	if speed > Hero.WALK_SPEED * 1.6:
		_puff(_step_dust)


func _turn_head(delta: float, hero: Node3D, target: Node3D, standing: bool) -> void:
	if _head == null:
		return
	var wanted: Vector2 = Vector2.ZERO
	if target:
		var offset: Vector3 = hero.to_local(target.global_position)
		var turn: float = atan2(offset.x, offset.z)
		if absf(turn) < 1.9:
			var level: float = Vector2(offset.x, offset.z).length()
			wanted.x = clampf(turn, -HEAD_TURN_MOST, HEAD_TURN_MOST)
			wanted.y = clampf(
				atan2(HEAD_HEIGHT - offset.y - 0.5, maxf(level, 0.2)) * 0.6,
				-HEAD_NOD_MOST,
				HEAD_NOD_MOST
			)
	elif standing:
		_glance_in -= delta
		if _glance_in <= 0.0:
			_glance = Vector2(randf_range(-0.75, 0.75), randf_range(-0.12, 0.18))
			_glance_left = GLANCE_HOLD
			_glance_in = randf_range(GLANCE_EVERY.x, GLANCE_EVERY.y)
		if _glance_left > 0.0:
			_glance_left -= delta
			wanted = _glance
	else:
		_glance_left = 0.0
	_look = _look.lerp(wanted, 1.0 - exp(-HEAD_EASE * delta))
	_head.turn = _look


func _puff(dust: CPUParticles3D) -> void:
	if not dust.is_inside_tree():
		return
	dust.restart()
	dust.emitting = true


## Round puffs that swell and shrink away, staying where they were kicked up.
func _dust(amount: int, seconds: float, force: float) -> CPUParticles3D:
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.albedo_color = DUST
	look.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	look.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 0.07
	ball.height = 0.14
	ball.radial_segments = 10
	ball.rings = 5
	ball.material = look
	var size: Curve = Curve.new()
	size.add_point(Vector2(0.0, 0.3))
	size.add_point(Vector2(0.3, 1.0))
	size.add_point(Vector2(1.0, 0.0))
	var dust: CPUParticles3D = CPUParticles3D.new()
	dust.mesh = ball
	dust.amount = amount
	dust.lifetime = seconds
	dust.one_shot = true
	dust.emitting = false
	dust.explosiveness = 1.0
	dust.local_coords = false
	dust.direction = Vector3.UP
	dust.spread = 82.0
	dust.flatness = 0.7
	dust.initial_velocity_min = 0.5 * force
	dust.initial_velocity_max = 1.3 * force
	dust.damping_min = 2.5
	dust.damping_max = 3.5
	dust.gravity = Vector3(0.0, 0.5, 0.0)
	dust.scale_amount_min = 0.6
	dust.scale_amount_max = 1.2
	dust.scale_amount_curve = size
	dust.position = Vector3(0.0, 0.05, 0.0)
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)
	return dust
