class_name Powered
extends Node3D
## Something that is switched on by its inputs: a door, a machine. Wires
## register themselves as inputs. It is on when all of them are on, or when
## any is if `require_all` is false. Being on, it can feed further wires.

signal state_changed(on: bool)

@export var require_all: bool = true

var _inputs: Dictionary = {}
var _on: bool = false


func add_input(source: Node) -> void:
	_inputs[source] = false


func set_input(source: Node, on: bool) -> void:
	_inputs[source] = on
	var result: bool = not _inputs.is_empty()
	if require_all:
		result = result and not _inputs.values().has(false)
	else:
		result = _inputs.values().has(true)
	if result != _on:
		_on = result
		_power_changed(_on)
		state_changed.emit(_on)


func is_on() -> bool:
	return _on


## How many inputs are on, and how many there are: for displays.
func inputs_on() -> Vector2i:
	return Vector2i(_inputs.values().count(true), _inputs.size())


func _power_changed(_now_on: bool) -> void:
	pass
