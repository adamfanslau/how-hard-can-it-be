class_name Balance
extends Node3D
## A panel that compares two things, each on or off (two fans): it is on
## while they agree. A lamp for each side shows what that side is doing, and
## the sign between them is a green "=" or a red one struck through. It
## hangs on a wall; its front is +z. A plain board for now.

signal state_changed(on: bool)

const BOARD: Color = Color("fffdf5")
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
	add_child(Greybox.box(Vector3(0.9, 0.5, 0.06), BOARD, Vector3(0.0, HEIGHT, 0.0)))
	_sign = Greybox.material(Lever.OFF_COLOUR)
	for row: float in [0.06, -0.06]:
		add_child(
			Greybox.box(Vector3(0.2, 0.05, 0.03), BOARD, Vector3(0.0, HEIGHT + row, 0.04), _sign)
		)
	_stroke = Greybox.box(Vector3(0.05, 0.34, 0.03), BOARD, Vector3(0.0, HEIGHT, 0.05), _sign)
	_stroke.rotation.z = -0.5
	add_child(_stroke)
	for index: int in 2:
		var lamp: StandardMaterial3D = Greybox.material(LOW)
		_lamps.append(lamp)
		var across: float = -0.3 if index == 0 else 0.3
		add_child(Greybox.box(Vector3(0.16, 0.3, 0.04), LOW, Vector3(across, HEIGHT, 0.04), lamp))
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
		state_changed.emit(_on)
