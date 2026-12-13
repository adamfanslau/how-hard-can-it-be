class_name Lift
extends Powered
## A goods lift: a block that rises out of the floor while it is powered and
## sinks back when it is not. Whatever stands on it goes with it, and nothing
## can get underneath. Its origin is the middle of its top, at floor level.

const DEAD_COLOUR: Color = Color("5b6478")
const LIVE_COLOUR: Color = Color("f7c948")

## How wide (x) and deep (z) the platform is.
@export var size: Vector2 = Vector2(2.0, 2.0)
## How far it goes up, in metres.
@export var rise: float = 1.8
@export var speed: float = 1.0

var _body: AnimatableBody3D
var _edge: StandardMaterial3D
var _height: float = 0.0


func _ready() -> void:
	var block: Vector3 = Vector3(size.x, rise + 0.2, size.y)
	_body = AnimatableBody3D.new()
	_body.sync_to_physics = true
	_body.add_child(Greybox.box(block, Color("2e3445"), Vector3(0, -block.y / 2.0, 0)))
	_body.add_child(Greybox.collider(block, Vector3(0, -block.y / 2.0, 0)))
	_edge = Greybox.material(DEAD_COLOUR)
	_body.add_child(
		Greybox.box(Vector3(size.x, 0.02, size.y), DEAD_COLOUR, Vector3(0, 0.004, 0), _edge)
	)
	_body.add_child(
		Greybox.box(
			Vector3(size.x - 0.3, 0.02, size.y - 0.3), Color("d9dce1"), Vector3(0, 0.008, 0)
		)
	)
	add_child(_body)


func _physics_process(delta: float) -> void:
	var goal: float = rise if is_on() else 0.0
	if _height != goal:
		_height = move_toward(_height, goal, speed * delta)
		_body.position.y = _height


## How far up it is now, in metres.
func height() -> float:
	return _height


func _power_changed(now_on: bool) -> void:
	_edge.albedo_color = LIVE_COLOUR if now_on else DEAD_COLOUR
	_set_on(now_on)
