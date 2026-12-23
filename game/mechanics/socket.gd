class_name Socket
extends Interactable
## A box on the wall with a slot for one carried thing: the fuse box. It is on
## while the slot is filled. The thing can be taken out again.

signal state_changed(on: bool)

@export var accepts: StringName = &"fuse"
## A carryable in the level that is in the slot when the shift starts.
@export var holds: NodePath

var item: Carryable

var _slot: Node3D
var _lamp: StandardMaterial3D
var _sound_in: StringName = &"fuse_in"
var _sound_out: StringName = &"fuse_out"


func _ready() -> void:
	_build()
	if not holds.is_empty():
		_start_filled.call_deferred()


## Makes the box, its lamp and the place the thing sits in.
func _build() -> void:
	reach = 1.3
	add_child(Kit.blocker(Vector3(0.7, 0.9, 0.24), Vector3(0.0, 0.75, 0.0)))
	var model: Node3D = Kit.model("fuse_box")
	add_child(model)
	_lamp = Kit.lamp(model, "lamp", Lever.OFF_COLOUR)
	_slot = Node3D.new()
	_slot.position = Vector3(0.0, 0.54, 0.2)
	add_child(_slot)


func is_on() -> bool:
	return item != null


func can_interact(hero: Hero) -> bool:
	if not enabled:
		return false
	if item == null:
		return hero.carrying != null and hero.carrying.kind == accepts
	return hero.carrying == null


func prompt_for(_hero: Hero) -> String:
	return ("Put the %s in" if item == null else "Take the %s out") % accepts


func interact(hero: Hero) -> void:
	hero.look_towards(global_position)
	if item == null:
		item = hero.take_carried()
		item.reparent(_slot, false)
		item.transform = Transform3D.IDENTITY
	else:
		var taken: Carryable = item
		item = null
		hero.pick_up(taken, true)
	Sfx.play(_sound_in if item else _sound_out)
	if item and Sfx.settled():
		Fx.sparks(self, _slot.position + Vector3(0.0, 0.2, 0.0), Color.WHITE, 9)
	_changed()


func _start_filled() -> void:
	item = get_node(holds) as Carryable
	item.enabled = false
	item.loose = false
	item.reparent(_slot, false)
	item.transform = Transform3D.IDENTITY
	_changed()


func _changed() -> void:
	Kit.shine(_lamp, Lever.ON_COLOUR if is_on() else Lever.OFF_COLOUR)
	state_changed.emit(is_on())
