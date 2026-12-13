class_name Door
extends Powered
## A door that is open while it is powered. The panel sinks into the floor.
## It never shuts on anyone: it waits until the doorway is clear. `is_on()`
## says whether it is really open.

const SHUT_COLOUR: Color = Color("e4572e")
const OPEN_COLOUR: Color = Color("3fb96b")

@export var size: Vector3 = Vector3(1.2, 2.0, 0.16)

var _panel: StaticBody3D
var _collider: CollisionShape3D
var _lamp: StandardMaterial3D
var _doorway: Area3D


func _ready() -> void:
	_panel = StaticBody3D.new()
	_panel.position = Vector3(0.0, size.y / 2.0, 0.0)
	_panel.add_child(Greybox.box(size, Color("1f9a8e")))
	_collider = Greybox.collider(size)
	_panel.add_child(_collider)
	add_child(_panel)
	_lamp = Greybox.material(SHUT_COLOUR)
	add_child(Greybox.box(Vector3(0.3, 0.16, 0.3), SHUT_COLOUR, Vector3(0, size.y + 0.2, 0), _lamp))
	_doorway = Area3D.new()
	_doorway.add_child(
		Greybox.collider(
			Vector3(size.x - 0.1, size.y - 0.2, size.z + 0.3), Vector3(0, size.y / 2.0, 0)
		)
	)
	add_child(_doorway)


func _physics_process(_delta: float) -> void:
	if is_on() and not is_powered() and not _someone_in_the_way():
		_move(false)


func _power_changed(now_on: bool) -> void:
	if now_on:
		_move(true)


func _someone_in_the_way() -> bool:
	for body: Node3D in _doorway.get_overlapping_bodies():
		if body is CharacterBody3D:
			return true
	return false


func _move(open: bool) -> void:
	_set_on(open)
	_lamp.albedo_color = OPEN_COLOUR if open else SHUT_COLOUR
	_collider.set_deferred(&"disabled", open)
	var height: float = -size.y / 2.0 + 0.04 if open else size.y / 2.0
	create_tween().tween_property(_panel, "position:y", height, 0.5)
