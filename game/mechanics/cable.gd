class_name Cable
extends Node3D
## A cable on a reel, with a plug on its end for the hero to carry to a
## socket. The cable lies where it was taken: it bends round whatever stood
## between the hero and the last bend, and straightens again when the hero
## comes back. It has a length, counted along those bends, and holds the
## hero back when it is used up. So the way round a thing matters.
##
## The node is the reel, which stays put. It is live while its source is on
## (`live_from`; with none, always), and so is a socket its plug is in.

signal state_changed(on: bool)

const THICK: float = 0.035
## How high above the floor the cable looks for things in its way.
const EYE: float = 0.25
## Where it leaves the reel, measured from the reel's foot.
const SPOUT: Vector3 = Vector3(0.0, 0.05, 0.27)
const MOST_BENDS: int = 24
## Seconds between two twangs of a cable pulled tight.
const TWANG_EVERY: float = 0.9

## Metres of cable, from the reel to the plug.
@export var length: float = 6.0
@export var colour: Color = Color("f2705c")
## What makes it live. Empty: it always is.
@export var live_from: NodePath
## Where the plug lies when the shift starts, measured from the reel.
@export var plug_at: Vector3 = Vector3(0.0, 0.0, 0.9)
## Where the cable already bends when the shift starts, in order from the
## reel and measured from it: a cable somebody wound round something. Each
## place must be in sight of the one before, and the plug of the last.
@export var lay: PackedVector3Array = PackedVector3Array()

var plug: Plug

var _source: Node
var _bends: Array[Vector3] = []
## Where the free end was a step ago: in sight of the last bend.
var _was_at: Vector3
var _skin: StandardMaterial3D
var _lamp: StandardMaterial3D
var _tube: CylinderMesh
var _ball: SphereMesh
var _pieces: Array[MeshInstance3D] = []
var _joints: Array[MeshInstance3D] = []
var _twang: float = 0.0
var _taut: bool = false


func _init() -> void:
	plug = Plug.new()
	plug.name = "Plug"
	plug.cable = self
	add_child(plug)


func _ready() -> void:
	plug.position = plug_at
	add_child(Kit.blocker(Vector3(0.56, 0.6, 0.44), Vector3(0.0, 0.3, 0.0)))
	var model: Node3D = Kit.model("reel")
	add_child(model)
	Kit.lamp(model, "drum", colour, false)
	_lamp = Kit.lamp(model, "lamp", Lever.OFF_COLOUR)
	_skin = Greybox.material(colour)
	_tube = CylinderMesh.new()
	_tube.top_radius = THICK
	_tube.bottom_radius = THICK
	_tube.height = 1.0
	_tube.radial_segments = 8
	_tube.rings = 1
	_tube.material = _skin
	_ball = SphereMesh.new()
	_ball.radius = THICK
	_ball.height = THICK * 2.0
	_ball.radial_segments = 8
	_ball.rings = 4
	_ball.material = _skin
	_was_at = to_global(plug_at)
	for place: Vector3 in lay:
		_bends.append(to_global(place))
	if not live_from.is_empty():
		_source = get_node(live_from)
		_source.connect(&"state_changed", _on_source_changed)
	_show.call_deferred()


func is_on() -> bool:
	return _source == null or _source.call(&"is_on")


## Where the cable leaves the reel.
func spout() -> Vector3:
	return to_global(SPOUT)


## Metres of cable lying between the reel and `end`, round the bends.
func used(end: Vector3) -> float:
	var total: float = 0.0
	var from: Vector3 = spout()
	for bend: Vector3 in _bends:
		total += _flat(from, bend)
		from = bend
	return total + _flat(from, end)


## True if there is cable enough to take the plug on from where it is to `place`.
func reaches(place: Vector3) -> bool:
	var end: Vector3 = _end()
	return used(end) + _flat(end, place) <= length + 0.05


## Whether the cable is pulled tight at the moment.
func is_taut() -> bool:
	return _taut


## How many times the cable bends round something on its way.
func bends() -> int:
	return _bends.size()


## What is left of the speed of the hero carrying the plug: nothing of the
## part that would take it further than the cable goes.
func restrain(hero: Hero, velocity: Vector3) -> Vector3:
	var end: Vector3 = hero.global_position
	var out: Vector3 = end - _last()
	out.y = 0.0
	var over: float = used(end) - length
	_taut = over >= 0.0
	if not _taut or out.length() < 0.01:
		return velocity
	var along: Vector3 = out.normalized()
	var away: float = velocity.dot(along)
	if away > 0.0:
		velocity -= along * away
		if away > 0.5 and _twang <= 0.0:
			_twang = TWANG_EVERY
			Sfx.play(&"cable_taut")
			hero.bubble(&"dots", 0.8)
	# Walking a curve at full stretch drifts outwards: draw it back in.
	if over > 0.02:
		velocity -= along * minf(over * 8.0, 2.0)
	return velocity


func _physics_process(delta: float) -> void:
	_twang -= delta
	var end: Vector3 = _end()
	if plug.holder == null:
		_taut = false
	if end.distance_to(_was_at) > 0.001:
		_follow(end)
	_draw(end)


## The free end of the cable, on the floor: the hero carrying the plug, the
## plug where it lies, or the floor in front of the socket it is in.
func _end() -> Vector3:
	if plug.holder:
		return plug.holder.global_position
	if plug.loose:
		return plug.global_position
	var socket: PlugSocket = plug.get_parent().get_parent() as PlugSocket
	return socket.foot() if socket else plug.global_position


func _last() -> Vector3:
	return _bends[-1] if not _bends.is_empty() else spout()


## Keeps the bends true as the end moves: lets go of those no longer needed,
## and makes one where something has come between the last one and the end.
func _follow(end: Vector3) -> void:
	while not _bends.is_empty():
		var before: Vector3 = _bends[-2] if _bends.size() > 1 else spout()
		if not _open(before, _bends[-1], end):
			break
		_bends.pop_back()
	var far_enough: bool = _flat(_was_at, _last()) > 0.05
	if not _clear(_last(), end) and far_enough and _bends.size() < MOST_BENDS:
		_bends.append(_was_at)
	_was_at = end


## True if nothing stands anywhere between `before` and the stretch from
## `bend` to `end`, so that the bend can be let go of. Only looking along the
## straight line would let the cable jump to the other side of a pillar.
func _open(before: Vector3, bend: Vector3, end: Vector3) -> bool:
	for step: int in 4:
		if not _clear(before, bend.lerp(end, (step + 1) / 4.0)):
			return false
	return true


## True if nothing that stays put stands between two places on the floor.
## Crates and the hero do not count: a cable lies under what is put on it.
func _clear(a: Vector3, b: Vector3) -> bool:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		a + Vector3.UP * EYE, b + Vector3.UP * EYE
	)
	var skip: Array[RID] = []
	for node: Node in get_tree().get_nodes_in_group(&"heavy"):
		if node is CollisionObject3D:
			skip.append((node as CollisionObject3D).get_rid())
	ray.exclude = skip
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _on_source_changed(_on: bool) -> void:
	_show()
	state_changed.emit(is_on())


func _show() -> void:
	Kit.shine(_lamp, Lever.ON_COLOUR if is_on() else Lever.OFF_COLOUR)
	_skin.albedo_color = colour if is_on() else colour.darkened(0.35)


## Lays the cable out: along the floor from bend to bend, and up to the plug.
func _draw(end: Vector3) -> void:
	var lift: Vector3 = Vector3.UP * THICK
	var points: Array[Vector3] = [spout()]
	for bend: Vector3 in _bends:
		points.append(bend + lift)
	var tail: Vector3 = plug.global_position
	if plug.loose:
		tail += lift
	else:
		# It comes off the floor a step short of whoever, or whatever, holds it.
		var back: Vector3 = _last() - end
		back.y = 0.0
		var short: float = minf(0.3, back.length() * 0.5)
		points.append(end + back.normalized() * short + lift)
	points.append(tail)
	var count: int = points.size() - 1
	while _pieces.size() < count:
		var piece: MeshInstance3D = MeshInstance3D.new()
		piece.mesh = _tube
		add_child(piece)
		_pieces.append(piece)
		var joint: MeshInstance3D = MeshInstance3D.new()
		joint.mesh = _ball
		add_child(joint)
		_joints.append(joint)
	for index: int in _pieces.size():
		var shown: bool = index < count and points[index].distance_to(points[index + 1]) > 0.002
		_pieces[index].visible = shown
		_joints[index].visible = shown
		if shown:
			_pieces[index].global_transform = Pipe.along(points[index], points[index + 1])
			_joints[index].global_position = points[index + 1]
