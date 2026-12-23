class_name Port
extends Node3D
## A second way out of a part, for a wire or a pipe to start from: the side
## branch of a valve. The part it belongs to switches it.

signal state_changed(on: bool)

var _on: bool = false


func is_on() -> bool:
	return _on


func set_on(value: bool) -> void:
	if value == _on:
		return
	_on = value
	state_changed.emit(_on)
