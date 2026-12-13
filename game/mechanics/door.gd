class_name Door
extends Powered
## A door that is open while it is powered. The panel sinks into the floor.

const SHUT_COLOUR: Color = Color("e4572e")
const OPEN_COLOUR: Color = Color("3fb96b")

@export var size: Vector3 = Vector3(1.2, 2.0, 0.16)

var _panel: StaticBody3D
var _collider: CollisionShape3D
var _lamp: StandardMaterial3D


func _ready() -> void:
	_panel = StaticBody3D.new()
	_panel.position = Vector3(0.0, size.y / 2.0, 0.0)
	_panel.add_child(Greybox.box(size, Color("1f9a8e")))
	_collider = Greybox.collider(size)
	_panel.add_child(_collider)
	add_child(_panel)
	_lamp = Greybox.material(SHUT_COLOUR)
	add_child(Greybox.box(Vector3(0.3, 0.16, 0.3), SHUT_COLOUR, Vector3(0, size.y + 0.2, 0), _lamp))


func _power_changed(now_on: bool) -> void:
	_lamp.albedo_color = OPEN_COLOUR if now_on else SHUT_COLOUR
	_collider.set_deferred(&"disabled", now_on)
	var height: float = -size.y / 2.0 + 0.04 if now_on else size.y / 2.0
	create_tween().tween_property(_panel, "position:y", height, 0.5)
