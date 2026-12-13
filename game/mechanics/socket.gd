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


func _ready() -> void:
	reach = 1.3
	add_child(Greybox.solid(Vector3(0.7, 0.9, 0.24), Color("d9dce1"), Vector3(0.0, 0.75, 0.0)))
	add_child(Greybox.box(Vector3(0.34, 0.5, 0.06), Color("2e3445"), Vector3(0.0, 0.72, 0.13)))
	_lamp = Greybox.material(Lever.OFF_COLOUR)
	add_child(Greybox.box(Vector3(0.14, 0.1, 0.06), Lever.OFF_COLOUR, Vector3(0, 1.1, 0.13), _lamp))
	_slot = Node3D.new()
	_slot.position = Vector3(0.0, 0.54, 0.2)
	add_child(_slot)
	if not holds.is_empty():
		_start_filled.call_deferred()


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
		hero.pick_up(taken)
	_changed()


func _start_filled() -> void:
	item = get_node(holds) as Carryable
	item.enabled = false
	item.reparent(_slot, false)
	item.transform = Transform3D.IDENTITY
	_changed()


func _changed() -> void:
	_lamp.albedo_color = Lever.ON_COLOUR if is_on() else Lever.OFF_COLOUR
	state_changed.emit(is_on())
