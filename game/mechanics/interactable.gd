class_name Interactable
extends Node3D
## Something the hero can use by standing next to it and pressing the interact
## key. Parts extend this and override `interact`.

## Shown on screen when the hero is in reach: "Pull the lever".
@export var prompt: String = "Use"
## How close the hero has to be, in metres along the floor.
@export var reach: float = 1.2

var enabled: bool = true


func _enter_tree() -> void:
	add_to_group(&"interactable")


func can_interact(_hero: Hero) -> bool:
	return enabled


func prompt_for(_hero: Hero) -> String:
	return prompt


func interact(_hero: Hero) -> void:
	pass
