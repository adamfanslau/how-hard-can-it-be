class_name Gear
extends Carryable
## A gear the hero carries and hangs on a peg of a `GearBoard`. It comes in
## three sizes whose teeth all fit each other. It lies flat on the floor and
## in the hands; its origin is the middle of its underside.

enum Size { SMALL, MEDIUM, LARGE }

## The radius at which two gears touch, by size.
const RADII: Array[float] = [0.15, 0.25, 0.35]
const MODELS: Array[String] = ["gear_small", "gear_medium", "gear_large"]
## How much room a tooth and its gap take along the rim: the same on every
## gear, as in art/blender/lib/parts.py.
const TOOTH: float = TAU * 0.15 / 12.0
## How far a gear's teeth stand out past the radius at which it touches.
const TIP: float = 0.026

@export var size: Size = Size.SMALL

## The model, which a board turns about its own upright.
var wheel: Node3D


func _ready() -> void:
	kind = &"gear"
	prompt = "Pick up the gear"
	reach = 1.0
	wheel = Kit.model(MODELS[size])
	add_child(wheel)


func radius() -> float:
	return RADII[size]


func teeth() -> int:
	return roundi(TAU * radius() / TOOTH)
