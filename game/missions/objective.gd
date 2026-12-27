class_name Objective
extends Resource
## One line on a mission's checklist. It is ticked while the level node it
## watches is on.

@export var id: StringName
@export var text: String
## A node in the level with `is_on()` and a `state_changed` signal, given as a
## path from the level's root node.
@export var source: NodePath
## What the member of staff adds to their note when the player has been stuck
## on this for a while: one line at a time, each giving away a little more.
@export var hints: PackedStringArray = []
## A job of the shift's second stage: it is not on the checklist until the
## second note arrives, though it can be done before.
@export var late: bool = false
