class_name Objective
extends Resource
## One line on a mission's checklist. It is ticked while the level node it
## watches is on.

@export var id: StringName
@export var text: String
## A node in the level with `is_on()` and a `state_changed` signal, given as a
## path from the level's root node.
@export var source: NodePath
