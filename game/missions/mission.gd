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
@export var objectives: Array[Objective] = []
## The objectives' ids in the order a stuck player is helped with them, where
## that is not the order of the checklist. Empty means the checklist's order.
@export var hint_order: Array[StringName] = []


## "Shift 1 · Clever Clogs AI"
func heading() -> String:
	return "Shift %d · %s" % [number, workplace]


## Which objective a stuck player needs help with: the first one in the hint
## order that is not done and has a hint. `done` says which are ticked. -1 if
## there is none.
func to_hint(done: Array[bool]) -> int:
	var order: Array[int] = []
	for id: StringName in hint_order:
		for index: int in objectives.size():
			if objectives[index].id == id:
				order.append(index)
	if order.is_empty():
		order.assign(range(objectives.size()))
	for index: int in order:
		if not done[index] and not objectives[index].hints.is_empty():
			return index
	return -1
