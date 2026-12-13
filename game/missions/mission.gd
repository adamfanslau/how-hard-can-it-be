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


## "Shift 1 · Clever Clogs AI"
func heading() -> String:
	return "Shift %d · %s" % [number, workplace]
