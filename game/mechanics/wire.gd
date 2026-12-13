class_name Wire
extends Node3D
## Joins one source (anything with `is_on()` and a `state_changed` signal) to
## one Powered target, and draws the cable between them on the floor. The cable
## lights up while the source is on, so the player can read the machine.

const LIT: Color = Color("f7c948")
const DARK: Color = Color("5b6478")
const WIDTH: float = 0.09

@export var source: NodePath
@export var target: NodePath
## Floor points the cable passes through between the two ends. Empty: it runs
## along x, then along z.
@export var route: PackedVector3Array = PackedVector3Array()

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
	_on_source_changed.call_deferred(_source.call(&"is_on"))


func is_on() -> bool:
	return _source.call(&"is_on")


func _on_source_changed(on: bool) -> void:
	_material.albedo_color = LIT if on else DARK
	_target.set_input(self, on)


func _draw_cable() -> void:
	var from: Vector3 = (_source as Node3D).global_position
	var to: Vector3 = _target.global_position
	var points: Array[Vector3] = [from]
	if route.is_empty():
		points.append(Vector3(to.x, 0.0, from.z))
	else:
		points.append_array(Array(route))
	points.append(to)
	for index: int in points.size() - 1:
		var a: Vector3 = Vector3(points[index].x, 0.012, points[index].z)
		var b: Vector3 = Vector3(points[index + 1].x, 0.012, points[index + 1].z)
		var span: Vector3 = (b - a).abs() + Vector3(WIDTH, 0.024, WIDTH)
		var piece: MeshInstance3D = Greybox.box(span, DARK, Vector3.ZERO, _material)
		add_child(piece)
		piece.global_position = (a + b) / 2.0
