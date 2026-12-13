class_name Powered
extends Node3D
## Something that is switched on by its inputs: a door, a machine. Wires
## register themselves as inputs. It has power when all of them are on, or
## when any is if `require_all` is false. Most parts are on the moment they
## have power; one that takes its time (a door that waits for a clear doorway)
## overrides `_power_changed`. Being on, it can feed further wires.

signal state_changed(on: bool)

@export var require_all: bool = true

var _inputs: Dictionary = {}
var _powered: bool = false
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
	if result != _powered:
		_powered = result
		_power_changed(_powered)


func is_on() -> bool:
	return _on


## True while the inputs say it should be on, whether or not it has got there.
func is_powered() -> bool:
	return _powered


## How many inputs are on, and how many there are: for displays.
func inputs_on() -> Vector2i:
	return Vector2i(_inputs.values().count(true), _inputs.size())


## Called when power arrives or goes. Override to react; call `_set_on` when
## the part has really switched.
func _power_changed(now_on: bool) -> void:
	_set_on(now_on)


func _set_on(value: bool) -> void:
	if value == _on:
		return
	_on = value
	state_changed.emit(_on)
