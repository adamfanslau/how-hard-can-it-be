class_name GreyboxBlock
extends StaticBody3D
## A plain solid box: a platform, a step, a bit of floor. Its origin is its centre.

@export var size: Vector3 = Vector3.ONE
@export var colour: Color = Color("b7aceb")
## Off when a room's art draws this block: it then only stops the hero.
@export var shown: bool = true


func _ready() -> void:
	if shown:
		add_child(Greybox.box(size, colour))
	add_child(Greybox.collider(size))
