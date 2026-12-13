class_name Lever
extends Interactable
## A lever with two positions. The hero pulls it; it stays where it is put.

signal state_changed(on: bool)

## Seconds into the hero's PullLever clip at which the lever moves.
const PULL_MOMENT: float = 0.6
const OFF_COLOUR: Color = Color("e4572e")
const ON_COLOUR: Color = Color("3fb96b")

@export var on: bool = false

var _handle: Node3D
var _knob: StandardMaterial3D
var _moving: bool = false


func _init() -> void:
	prompt = "Pull the lever"


func _ready() -> void:
	add_child(Greybox.solid(Vector3(0.36, 1.0, 0.22), Color("2e3445"), Vector3(0.0, 0.5, 0.0)))
	_handle = Node3D.new()
	_handle.position = Vector3(0.0, 0.8, 0.14)
	add_child(_handle)
	_handle.add_child(Greybox.box(Vector3(0.06, 0.42, 0.06), Color("d9dce1"), Vector3(0, 0.2, 0)))
	_knob = Greybox.material(OFF_COLOUR)
	_handle.add_child(
		Greybox.box(Vector3(0.16, 0.16, 0.16), OFF_COLOUR, Vector3(0, 0.44, 0), _knob)
	)
	_show(false)


func is_on() -> bool:
	return on


func can_interact(hero: Hero) -> bool:
	return enabled and not _moving and hero.carrying == null


func interact(hero: Hero) -> void:
	if not hero.emote(&"PullLever", &"Determined"):
		return
	hero.look_towards(global_position)
	_moving = true
	await get_tree().create_timer(PULL_MOMENT).timeout
	_moving = false
	set_on(not on)


func set_on(value: bool) -> void:
	on = value
	_show(true)
	state_changed.emit(on)


func _show(animated: bool) -> void:
	_knob.albedo_color = ON_COLOUR if on else OFF_COLOUR
	var angle: float = deg_to_rad(55.0 if on else -35.0)
	if animated:
		create_tween().tween_property(_handle, "rotation:x", angle, 0.18)
	else:
		_handle.rotation.x = angle
