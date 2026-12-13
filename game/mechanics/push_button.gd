class_name PushButton
extends Interactable
## A button on a pedestal. Pressing it sends `pressed` once; it has no state.

signal pressed

const PRESS_MOMENT: float = 0.32

var _cap: MeshInstance3D


func _ready() -> void:
	add_child(Greybox.solid(Vector3(0.4, 0.7, 0.4), Color("2e3445"), Vector3(0.0, 0.35, 0.0)))
	_cap = Greybox.box(Vector3(0.28, 0.1, 0.28), Color("f7c948"), Vector3(0.0, 0.75, 0.0))
	add_child(_cap)


func can_interact(hero: Hero) -> bool:
	return enabled and hero.carrying == null


func interact(hero: Hero) -> void:
	if not hero.emote(&"PressButton", &"Neutral"):
		return
	hero.look_towards(global_position)
	await get_tree().create_timer(PRESS_MOMENT).timeout
	var dip: Tween = create_tween()
	dip.tween_property(_cap, "position:y", 0.71, 0.06)
	dip.tween_property(_cap, "position:y", 0.75, 0.2)
	pressed.emit()
