class_name ExitZone
extends Area3D
## The way out. It is on while the hero stands in it.

signal state_changed(on: bool)

@export var size: Vector3 = Vector3(1.6, 2.0, 2.0)

var _inside: int = 0


func _ready() -> void:
	add_child(Greybox.collider(size, Vector3(0.0, size.y / 2.0, 0.0)))
	add_child(Greybox.box(Vector3(size.x, 0.02, size.z), Color("3fb96b"), Vector3(0, 0.011, 0)))
	body_entered.connect(_on_body.bind(1))
	body_exited.connect(_on_body.bind(-1))


func is_on() -> bool:
	return _inside > 0


func _on_body(body: Node3D, change: int) -> void:
	if body is Hero:
		_inside += change
		state_changed.emit(is_on())
