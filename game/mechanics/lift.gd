class_name Lift
extends Powered
## A goods lift: a block that rises out of the floor while it is powered and
## sinks back when it is not. Whatever stands on it goes with it, and nothing
## can get underneath. Its origin is the middle of its top, at floor level.

const DEAD_COLOUR: Color = Color("5b6478")
const LIVE_COLOUR: Color = Color("f7c948")
## The platform size and column depth the lift model is drawn at.
const MODEL_SIZE: Vector2 = Vector2(2.0, 2.0)
const MODEL_DEPTH: float = 2.0

## How wide (x) and deep (z) the platform is.
@export var size: Vector2 = Vector2(2.0, 2.0)
## How far it goes up, in metres.
@export var rise: float = 1.8
@export var speed: float = 1.0

var _body: AnimatableBody3D
var _edge: StandardMaterial3D
var _height: float = 0.0
var _moving: bool = false


func _ready() -> void:
	var block: Vector3 = Vector3(size.x, rise + 0.2, size.y)
	_body = AnimatableBody3D.new()
	_body.sync_to_physics = true
	_body.add_child(Greybox.collider(block, Vector3(0, -block.y / 2.0, 0)))
	var model: Node3D = Kit.model("lift")
	model.scale = Vector3(size.x / MODEL_SIZE.x, block.y / MODEL_DEPTH, size.y / MODEL_SIZE.y)
	_body.add_child(model)
	_edge = Kit.lamp(model, "edge", DEAD_COLOUR)
	add_child(_body)


func _physics_process(delta: float) -> void:
	var goal: float = rise if is_on() else 0.0
	if _height != goal:
		if not _moving:
			Sfx.play(&"lift")
		_height = move_toward(_height, goal, speed * delta)
		_body.position.y = _height
	_moving = _height != goal


## How far up it is now, in metres.
func height() -> float:
	return _height


func _power_changed(now_on: bool) -> void:
	_edge.albedo_color = LIVE_COLOUR if now_on else DEAD_COLOUR
	_set_on(now_on)
