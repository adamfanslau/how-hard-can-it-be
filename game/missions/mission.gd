class_name Mission
extends Resource
## One shift at one workplace: what the player is told and what has to be done.

@export var workplace: String
@export var title: String
@export_multiline var briefing: String
@export var objectives: Array[Objective] = []
