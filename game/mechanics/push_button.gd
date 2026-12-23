class_name PushButton
extends Interactable
## A button on a pedestal. Pressing it sends `pressed` once; it has no state.

signal pressed

const PRESS_MOMENT: float = 0.32

var _cap: Node3D


func _ready() -> void:
	add_child(Kit.blocker(Vector3(0.4, 0.7, 0.4), Vector3(0.0, 0.35, 0.0)))
	var model: Node3D = Kit.model("button")
	add_child(model)
	_cap = Kit.pivot(model, ["cap"])


func can_interact(hero: Hero) -> bool:
	return enabled and hero.carrying == null


func interact(hero: Hero) -> void:
	if not hero.emote(&"PressButton", &"Neutral"):
		return
	hero.look_towards(global_position)
	await get_tree().create_timer(PRESS_MOMENT).timeout
	Sfx.play(&"button")
	if Sfx.settled():
		Fx.ring(self, Vector3(0.0, 0.05, 0.0), Color("f7c948"), 0.55)
	var dip: Tween = create_tween()
	dip.tween_property(_cap, "position:y", -0.045, 0.06)
	dip.tween_property(_cap, "position:y", 0.0, 0.2)
	pressed.emit()
