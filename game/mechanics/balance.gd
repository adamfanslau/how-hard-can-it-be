class_name Balance
extends Node3D
## A panel that compares two things, each on or off (two fans): it is on
## while they agree. A lamp for each side shows what that side is doing, and
## the sign between them is a green "=" or a red one struck through. It
## hangs on a wall; its front is +z. The names under its lamps are drawn in
## its model (art/blender/lib/parts.py).

signal state_changed(on: bool)

const HIGH: Color = Color("4da3e8")
const LOW: Color = Color("5b6478")
const HEIGHT: float = 1.1

@export var left: NodePath
@export var right: NodePath

var _sides: Array[Node] = []
var _lamps: Array[StandardMaterial3D] = []
var _sign: StandardMaterial3D
var _stroke: MeshInstance3D
var _on: bool = false


func _ready() -> void:
	add_child(Kit.blocker(Vector3(0.9, 0.5, 0.1), Vector3(0.0, HEIGHT, 0.0)))
	var model: Node3D = Kit.model("balance")
	add_child(model)
	_sign = Kit.lamp(model, "sign", Lever.OFF_COLOUR)
	# The stroke is part of the sign: one colour for both.
	_stroke = Kit.piece(model, "stroke")
	for surface: int in _stroke.mesh.get_surface_count():
		_stroke.set_surface_override_material(surface, _sign)
	for index: int in 2:
		_lamps.append(Kit.lamp(model, "lamp_left" if index == 0 else "lamp_right", LOW))
		var side: Node = get_node(left if index == 0 else right)
		side.connect(&"state_changed", _on_side_changed)
		_sides.append(side)
	# Read the two sides once the level is ready: they are still settling.
	_update.call_deferred()


func is_on() -> bool:
	return _on


func _on_side_changed(_side_on: bool) -> void:
	_update()


func _update() -> void:
	for index: int in 2:
		Kit.shine(_lamps[index], HIGH if _sides[index].call(&"is_on") else LOW)
	var agree: bool = _sides[0].call(&"is_on") == _sides[1].call(&"is_on")
	Kit.shine(_sign, Lever.ON_COLOUR if agree else Lever.OFF_COLOUR)
	_stroke.visible = not agree
	if agree != _on:
		_on = agree
		if _on and Sfx.settled():
			Sfx.play(&"panel_ok")
		state_changed.emit(_on)
