class_name Carryable
extends Interactable
## A small thing the hero can pick up, carry and put down or plug in: a fuse.
## Its origin is the middle of its base.

## What it is, so that a socket can tell whether it fits.
@export var kind: StringName = &"fuse"
@export var colour: Color = Color("f7c948")

## True while it lies on the floor: not in anyone's hands, nor in a socket.
var loose: bool = true
## Who is carrying it, if anyone is.
var holder: Hero


func _ready() -> void:
	prompt = "Pick up the %s" % kind
	reach = 1.0
	if kind == &"fuse":
		add_child(Kit.model("fuse"))
		return
	# Anything without a model yet is a plain block in its colour.
	add_child(Greybox.box(Vector3(0.2, 0.36, 0.2), colour, Vector3(0.0, 0.18, 0.0)))
	add_child(Greybox.box(Vector3(0.24, 0.07, 0.24), Color("d9dce1"), Vector3(0.0, 0.035, 0.0)))
	add_child(Greybox.box(Vector3(0.24, 0.07, 0.24), Color("d9dce1"), Vector3(0.0, 0.325, 0.0)))


## What is left of the speed of the hero carrying it. A thing on a lead
## (a plug on its cable) holds the hero back.
func restrain(_hero: Hero, velocity: Vector3) -> Vector3:
	return velocity


## True if it can be moved to `place` with nobody carrying it, which a belt
## asks before it takes the thing along: a thing on a lead cannot.
func can_lie_at(_place: Vector3) -> bool:
	return true


func can_interact(hero: Hero) -> bool:
	return enabled and hero.carrying == null


func interact(hero: Hero) -> void:
	hero.pick_up(self)
