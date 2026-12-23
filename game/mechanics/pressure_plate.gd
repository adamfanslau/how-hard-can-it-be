class_name PressurePlate
extends Area3D
## A floor plate that is on only while something heavy stands on it: the hero
## or a crate (anything in the "heavy" group).

signal state_changed(on: bool)

const UP_COLOUR: Color = Color("e4572e")
const DOWN_COLOUR: Color = Color("3fb96b")

@export var size: float = 1.0

var _weights: Array[Node3D] = []
var _pad: Node3D
var _material: StandardMaterial3D


func _ready() -> void:
	var model: Node3D = Kit.model("pedal")
	model.scale = Vector3(size, 1.0, size)
	add_child(model)
	_material = Kit.lamp(model, "pad", UP_COLOUR, false)
	_pad = Kit.pivot(model, ["pad", "feet"])
	add_child(Greybox.collider(Vector3(size * 0.7, 0.4, size * 0.7), Vector3(0, 0.2, 0)))
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func is_on() -> bool:
	return not _weights.is_empty()


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group(&"heavy") and not _weights.has(body):
		_weights.append(body)
		if _weights.size() == 1:
			_changed()


func _on_body_exited(body: Node3D) -> void:
	if _weights.has(body):
		_weights.erase(body)
		if _weights.is_empty():
			_changed()


func _changed() -> void:
	_material.albedo_color = DOWN_COLOUR if is_on() else UP_COLOUR
	_pad.position.y = -0.023 if is_on() else 0.0
	Sfx.play(&"pedal_down" if is_on() else &"pedal_up")
	if is_on() and Sfx.settled():
		Fx.ring(self, Vector3(0.0, 0.06, 0.0), DOWN_COLOUR, size * 0.8)
	state_changed.emit(is_on())
