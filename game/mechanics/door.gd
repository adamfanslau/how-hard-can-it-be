class_name Door
extends Powered
## A door that is open while it is powered. The panel sinks into the floor.
## It never shuts on anyone: it waits until the doorway is clear. `is_on()`
## says whether it is really open.

const SHUT_COLOUR: Color = Color("e4572e")
const OPEN_COLOUR: Color = Color("3fb96b")
## The size the door model is drawn at.
const MODEL_SIZE: Vector3 = Vector3(1.2, 2.0, 0.16)

@export var size: Vector3 = Vector3(1.2, 2.0, 0.16)

var _panel: StaticBody3D
var _collider: CollisionShape3D
var _lamp: StandardMaterial3D
var _doorway: Area3D


func _ready() -> void:
	_panel = StaticBody3D.new()
	_panel.position = Vector3(0.0, size.y / 2.0, 0.0)
	_collider = Greybox.collider(size)
	_panel.add_child(_collider)
	add_child(_panel)
	var model: Node3D = Kit.model("door")
	model.scale = size / MODEL_SIZE
	add_child(model)
	_lamp = Kit.lamp(model, "lamp", SHUT_COLOUR)
	# The leaf rides on the body that blocks the doorway; the frame stays put.
	var leaf: MeshInstance3D = Kit.take(model, "panel")
	leaf.scale = model.scale
	leaf.position = Vector3(0.0, -size.y / 2.0, 0.0)
	_panel.add_child(leaf)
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
	Sfx.play(&"door_open" if open else &"door_close")
	if Sfx.settled():
		Fx.dust(self, Vector3(0.0, 0.05, 0.0), 5, size.x * 0.4)
	Kit.shine(_lamp, OPEN_COLOUR if open else SHUT_COLOUR)
	_collider.set_deferred(&"disabled", open)
	var height: float = -size.y / 2.0 + 0.04 if open else size.y / 2.0
	create_tween().tween_property(_panel, "position:y", height, 0.5)
