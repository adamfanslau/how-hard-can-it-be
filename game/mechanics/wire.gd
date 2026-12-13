class_name Wire
extends Node3D
## Joins one source (anything with `is_on()` and a `state_changed` signal) to
## one Powered target, and draws the cable between them on the floor. The cable
## lights up while it carries a signal, so the player can read the machine.
## An inverted wire carries a signal while its source is off: an interlock.

const LIT: Color = Color("f7c948")
const DARK: Color = Color("5b6478")
const WIDTH: float = 0.09

@export var source: NodePath
@export var target: NodePath
@export var inverted: bool = false
## Points the cable passes through between the two ends. Each stretch should
## run along one axis. Empty: it runs along x, then along z.
@export var route: PackedVector3Array = PackedVector3Array()
## Where the cable starts and ends, measured from the source and the target.
@export var from_offset: Vector3 = Vector3.ZERO
@export var to_offset: Vector3 = Vector3.ZERO

var _source: Node
var _target: Powered
var _material: StandardMaterial3D


func _ready() -> void:
	_source = get_node(source)
	_target = get_node(target) as Powered
	_target.add_input(self)
	_material = Greybox.material(DARK)
	_draw_cable()
	_source.connect(&"state_changed", _on_source_changed)
	# Read the source once everything in the level is ready, not now: a part
	# may still be settling into its starting state.
	_read_source.call_deferred()


func is_on() -> bool:
	return _source.call(&"is_on") != inverted


func _read_source() -> void:
	_on_source_changed(_source.call(&"is_on"))


func _on_source_changed(source_on: bool) -> void:
	var on: bool = source_on != inverted
	_material.albedo_color = LIT if on else DARK
	_target.set_input(self, on)


func _draw_cable() -> void:
	var from: Vector3 = (_source as Node3D).global_position + from_offset
	var to: Vector3 = _target.global_position + to_offset
	var points: Array[Vector3] = [from]
	if route.is_empty():
		points.append(Vector3(to.x, from.y, from.z))
	else:
		points.append_array(Array(route))
	points.append(to)
	for index: int in points.size() - 1:
		var a: Vector3 = points[index] + Vector3.UP * 0.012
		var b: Vector3 = points[index + 1] + Vector3.UP * 0.012
		var span: Vector3 = (b - a).abs() + Vector3(WIDTH, 0.024, WIDTH)
		var piece: MeshInstance3D = Greybox.box(span, DARK, Vector3.ZERO, _material)
		add_child(piece)
		piece.global_position = (a + b) / 2.0
