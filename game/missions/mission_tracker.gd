class_name MissionTracker
extends Node
## Watches a mission's objectives in the level it is a child of. The mission is
## complete at the first moment when every objective is ticked at once.

signal objective_changed(index: int, done: bool)
signal completed

@export var mission: Mission

var _done: Array[bool] = []
var _complete: bool = false


func _ready() -> void:
	if mission == null:
		return
	for index: int in mission.objectives.size():
		var watched: Node = get_parent().get_node(mission.objectives[index].source)
		_done.append(false)
		watched.connect(&"state_changed", _on_changed.bind(index))
		_read.call_deferred(watched, index)


## Reads an objective's starting state once the level is ready.
func _read(watched: Node, index: int) -> void:
	_on_changed(watched.call(&"is_on"), index)


func is_done(index: int) -> bool:
	return _done[index]


func is_complete() -> bool:
	return _complete


## Which objectives are ticked, in the order of the checklist.
func done() -> Array[bool]:
	return _done.duplicate()


func _on_changed(on: bool, index: int) -> void:
	if _done[index] == on:
		return
	_done[index] = on
	objective_changed.emit(index, on)
	if not _complete and not _done.has(false):
		_complete = true
		completed.emit()
