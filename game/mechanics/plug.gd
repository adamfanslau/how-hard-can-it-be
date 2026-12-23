class_name Plug
extends Carryable
## The plug on the end of a cable. It is carried like a fuse, but its cable
## has a length, and holds the hero back when it runs out. A `Cable` makes
## its own plug.

var cable: Cable


func _ready() -> void:
	kind = &"plug"
	prompt = "Pick up the plug"
	reach = 1.0
	var model: Node3D = Kit.model("plug")
	add_child(model)
	Kit.lamp(model, "body", cable.colour, false)


func restrain(hero: Hero, velocity: Vector3) -> Vector3:
	return cable.restrain(hero, velocity)


## True while the cable brings power to the plug.
func is_live() -> bool:
	return cable.is_on()
