extends Shift
## Shift 1: the server room. The design is docs/puzzles/server-room.md.
## The parts are wired together by the Wire nodes in the scene.

## The solution from the design page, as Autopilot steps. The test plays it.
const SOLUTION: Array[Array] = [
	["wait", 0.6],
	# Push the crate west, then north, to stand beside the storage platform.
	["goto", Vector2(3.5, 2.55)],
	["goto", Vector2(3.5, 1.8), true],
	["goto", Vector2(-2.0, 1.8), false, false],
	["goto", Vector2(-2.0, 2.75)],
	["goto", Vector2(-2.66, 2.75), true],
	["goto", Vector2(-2.66, 0.0), false, false],
	# Up onto the crate, up onto the platform, take the fuse.
	["goto", Vector2(-2.66, -0.7)],
	["goto", Vector2(-2.66, -1.9), true],
	["use"],
	# Down, and put the fuse in the fuse box.
	["goto", Vector2(-1.2, -1.9)],
	["goto", Vector2(-0.8, -2.7), true],
	["use"],
	# Pull the breaker.
	["goto", Vector2(3.6, -2.3)],
	["goto", Vector2(3.6, -2.75), true],
	["use"],
	# Push the crate east, then south onto the cooling pedal.
	["goto", Vector2(-4.0, 0.3)],
	["goto", Vector2(-4.0, -0.64), true],
	["goto", Vector2(2.5, -0.64), false, false],
	["goto", Vector2(2.5, -1.7)],
	["goto", Vector2(3.15, -1.7), true],
	["goto", Vector2(3.15, -0.25), false, false],
	# The rack runs, and the door stays shut: it is on the rack's cable now.
	["wait", 3.2],
	# Take the plug, and carry it twice round the water cooler, against the
	# way the cable was wound.
	["goto", Vector2(2.6, -0.9)],
	["goto", Vector2(2.55, -1.1), true],
	["use"],
	["goto", Vector2(2.5, -2.2)],
	["goto", Vector2(0.9, -2.2)],
	["goto", Vector2(0.9, -0.6)],
	["goto", Vector2(2.5, -0.6)],
	["goto", Vector2(2.5, -2.2)],
	["goto", Vector2(0.9, -2.2)],
	["goto", Vector2(0.9, -0.6)],
	["goto", Vector2(2.3, -0.5)],
	# Round the crate to the socket by the door, and plug it in.
	["goto", Vector2(2.3, 1.4)],
	["goto", Vector2(3.0, 2.55)],
	["use"],
	# Out of the door.
	["goto", Vector2(4.05, 2.0)],
	["goto", Vector2(5.9, 2.0)],
	["wait", 3.0],
]
## What a player tries first, for the test of the dead end: the plug straight
## to the door, with the cable still round the water cooler.
const STRAIGHT_THERE: Array[Array] = [
	["goto", Vector2(2.55, -1.1)],
	["use"],
	["goto", Vector2(2.3, 1.4)],
	["goto", Vector2(3.0, 2.55)],
]


func _ready() -> void:
	super()
	$CrateButton.pressed.connect($Crate.reset)
