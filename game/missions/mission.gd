class_name Mission
extends Resource
## One shift at one workplace: what the player is told and what has to be done.

## Which shift this is, counting from 1.
@export var number: int = 1
## The company, without the shift number: "Clever Clogs AI".
@export var workplace: String
@export var title: String
@export_multiline var briefing: String
## What a member of staff left on a sticky note, and who.
@export var note: String
@export var note_from: String
## A longer shift comes in two stages. When the level node `second_when`
## first switches on (the machine starts, the door is ready), a second note
## arrives with what the first one left out, and the `late` objectives are
## added to the checklist. Without `second_when` there is one stage.
@export var second_note: String
@export var second_from: String
@export var second_when: NodePath
@export var objectives: Array[Objective] = []
## The objectives' ids in the order a stuck player is helped with them, where
## that is not the order of the checklist. Empty means the checklist's order.
@export var hint_order: Array[StringName] = []


## "Shift 1 · Clever Clogs AI"
func heading() -> String:
	return "Shift %d · %s" % [number, workplace]


func has_second() -> bool:
	return not second_when.is_empty()


## Which objective a stuck player needs help with: the first one in the hint
## order that is not done and has a hint. `done` says which are ticked, and
## `second` whether the second note has arrived: before it has, a late
## objective gets no hint. -1 if there is none.
func to_hint(done: Array[bool], second: bool = true) -> int:
	var order: Array[int] = []
	for id: StringName in hint_order:
		for index: int in objectives.size():
			if objectives[index].id == id:
				order.append(index)
	if order.is_empty():
		order.assign(range(objectives.size()))
	for index: int in order:
		if objectives[index].late and not second:
			continue
		if not done[index] and not objectives[index].hints.is_empty():
			return index
	return -1
