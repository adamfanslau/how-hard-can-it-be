class_name GreyboxBlock
extends StaticBody3D
## A plain solid box: a platform, a step, a bit of floor. Its origin is its centre.

@export var size: Vector3 = Vector3.ONE
@export var colour: Color = Color("b7aceb")


func _ready() -> void:
	add_child(Greybox.box(size, colour))
	add_child(Greybox.collider(size))
