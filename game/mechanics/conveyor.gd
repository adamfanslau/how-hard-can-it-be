class_name Conveyor
extends Powered
## A conveyor set in the floor. While it has power it carries along whatever
## is on it: a crate, a fuse that was put down, the hero. It runs along its
## own x; power at its `Reverse` (a child, for a wire to end at) turns it
## round. Nothing on it can come to harm: what reaches the end is set down on
## the floor there. Its origin is the middle of the belt.

## Metres a second. Slower than the hero runs, faster than it walks.
const SPEED: float = 1.2
const WIDTH: float = 1.0
## How far past each end the belt still carries a thing, so that it clears
## the plate there.
const OVERRUN: float = 0.22
## Half the length of a small thing on the belt (a fuse, a plug), and the
## room left between two things that ride one behind the other.
const SMALL: float = 0.15
const GAP: float = 0.08
## Where the control post stands, and where its two wires end.
const POST: Vector3 = Vector3(0.0, 0.0, -0.85)
const RUN_AT: Vector3 = Vector3(-0.25, 0.0, -0.85)
const REVERSE_AT: Vector3 = Vector3(0.25, 0.0, -0.85)
const BELT: Shader = preload("res://look/belt.gdshader")

## Whole metres.
@export_range(2, 12) var length: int = 3

## Power here runs the belt the other way.
var reverse: Powered

var _surface: ShaderMaterial
var _lamp: StandardMaterial3D
var _arrow: Node3D
var _hum: AudioStreamPlayer
var _travel: float = 0.0
var _glow: float = 0.0


func _init() -> void:
	reverse = Powered.new()
	reverse.name = "Reverse"
	reverse.position = REVERSE_AT
	add_child(reverse)


func _ready() -> void:
	for index: int in length:
		var piece: Node3D = Kit.model("belt_mid")
		piece.position.x = index - (length - 1) / 2.0
		add_child(piece)
	for side: float in [-1.0, 1.0]:
		var end: Node3D = Kit.model("belt_end")
		end.position.x = side * length / 2.0
		end.rotation.y = 0.0 if side > 0.0 else PI
		add_child(end)
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(length, WIDTH)
	_surface = ShaderMaterial.new()
	_surface.shader = BELT
	_surface.set_shader_parameter(&"length_m", float(length))
	plane.material = _surface
	var belt: MeshInstance3D = MeshInstance3D.new()
	belt.mesh = plane
	belt.position.y = 0.019
	add_child(belt)
	var post: Node3D = Kit.model("belt_post")
	post.position = POST
	add_child(post)
	add_child(Kit.blocker(Vector3(0.22, 0.66, 0.22), POST + Vector3(0.0, 0.33, 0.0)))
	_lamp = Kit.lamp(post, "lamp", Lever.OFF_COLOUR)
	_arrow = Kit.pivot(post, ["arrow"])
	_hum = Sfx.loop(&"belt_run", self)
	reverse.state_changed.connect(_on_reversed)
	state_changed.connect(_on_running)
	_show()


## The way the belt carries things now, in the room's own directions.
func heading() -> Vector3:
	return global_basis.x.normalized() * (-1.0 if reverse.is_on() else 1.0)


## True if a thing standing at `place` is on the belt.
func carries(place: Vector3) -> bool:
	var local: Vector3 = to_local(place)
	return (
		absf(local.x) < length / 2.0 + OVERRUN
		and absf(local.z) < WIDTH / 2.0
		and absf(local.y) < 0.25
	)


func _physics_process(delta: float) -> void:
	_glow = move_toward(_glow, 1.0 if is_on() else 0.0, delta * 4.0)
	_surface.set_shader_parameter(&"running", _glow)
	if not is_on():
		return
	_travel += SPEED * delta
	_surface.set_shader_parameter(&"travel", _travel)
	var held: Crate = null
	for node: Node in get_tree().get_nodes_in_group(&"heavy"):
		var hero: Hero = node as Hero
		if hero and hero.gripping():
			held = hero.gripping()
	# What rides the belt, each with half its length along it.
	var riders: Array[Array] = []
	for node: Node in get_tree().get_nodes_in_group(&"heavy"):
		var body: Node3D = node as Node3D
		if body == null or not carries(body.global_position):
			continue
		if body is Crate:
			# A crate the temp has hold of stays where it is held.
			if body != held:
				riders.append([body, (body as Crate).size.x / 2.0])
		elif body is Hero:
			var hero: Hero = body as Hero
			if hero.is_on_floor() and not hero.gripping() and not hero.is_climbing():
				hero.ride += heading() * SPEED
	for node: Node in get_tree().get_nodes_in_group(&"interactable"):
		var item: Carryable = node as Carryable
		if item and item.loose and carries(item.global_position):
			riders.append([item, SMALL])
	# The one furthest along goes first, and the others queue behind it: a
	# thing is never carried into the one ahead, so a plug is not lost under
	# a crate at the belt's end.
	riders.sort_custom(func(a: Array, b: Array) -> bool: return _along(a[0]) > _along(b[0]))
	var front: float = INF
	for rider: Array in riders:
		var thing: Node3D = rider[0]
		var half: float = rider[1]
		var motion: Vector3 = _step(thing.global_position, delta, front - half - GAP)
		if thing is Crate:
			(thing as Crate).push(motion, true)
		elif (thing as Carryable).can_lie_at(thing.global_position + motion):
			thing.global_position += motion
		front = _along(thing) - half


## How far along the belt a thing is, the way the belt runs now, from its middle.
func _along(thing: Node3D) -> float:
	return (thing.global_position - global_position).dot(heading())


## How far the belt takes a thing at `place` in one step: never out of its
## own reach, so that turned round it can always fetch the thing back, and
## never past `most`, where the thing ahead of it begins.
func _step(place: Vector3, delta: float, most: float = INF) -> Vector3:
	var way: Vector3 = heading()
	var along: float = (place - global_position).dot(way)
	var left: float = minf(length / 2.0 + OVERRUN - 0.01, most) - along
	return way * clampf(SPEED * delta, 0.0, maxf(left, 0.0))


func _on_running(_on: bool) -> void:
	_show()
	if Sfx.settled():
		Sfx.play(&"belt_start" if is_on() else &"belt_stop")


func _on_reversed(_on: bool) -> void:
	_show()
	if is_on() and Sfx.settled():
		Sfx.play(&"belt_start")


func _show() -> void:
	Kit.shine(_lamp, Lever.ON_COLOUR if is_on() else Lever.OFF_COLOUR)
	_arrow.rotation.y = PI if reverse.is_on() else 0.0
	_surface.set_shader_parameter(&"way", -1.0 if reverse.is_on() else 1.0)
	if _hum.playing != is_on():
		_hum.playing = is_on()
