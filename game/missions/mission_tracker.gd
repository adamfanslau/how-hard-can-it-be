class_name MissionTracker
extends Node
## Watches a mission's objectives in the level it is a child of. The mission is
## complete at the first moment when every objective is ticked at once.

signal objective_changed(index: int, done: bool)
signal completed
## The shift's second stage has begun: its second note arrives.
signal second_stage

@export var mission: Mission

var _done: Array[bool] = []
var _complete: bool = false
var _second: bool = false


func _ready() -> void:
	if mission == null:
		return
	for index: int in mission.objectives.size():
		var watched: Node = get_parent().get_node(mission.objectives[index].source)
		_done.append(false)
		watched.connect(&"state_changed", _on_changed.bind(index))
		_read.call_deferred(watched, index)
	if mission.has_second():
		var starter: Node = get_parent().get_node(mission.second_when)
		starter.connect(&"state_changed", _on_starter_changed)
		_read_starter.call_deferred(starter)


## Reads an objective's starting state once the level is ready.
func _read(watched: Node, index: int) -> void:
	_on_changed(watched.call(&"is_on"), index)


func is_done(index: int) -> bool:
	return _done[index]


func is_complete() -> bool:
	return _complete


## True once the second note has arrived, and in a shift that has none.
func is_second() -> bool:
	return _second or mission == null or not mission.has_second()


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


func _read_starter(starter: Node) -> void:
	_on_starter_changed(starter.call(&"is_on"))


func _on_starter_changed(on: bool) -> void:
	if on and not _second:
		_second = true
		second_stage.emit()
