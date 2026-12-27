extends Shift
## Shift 4: the airlock. The design is docs/puzzles/airlock.md.
## The parts are wired together by the Wire nodes in the scene.

## The solution from the design page, as Autopilot steps. The test plays it.
const SOLUTION: Array[Array] = [
	["wait", 0.6],
	# Pull the inner door's handle: the inner door opens.
	["goto", Vector2(-2.6, -2.2)],
	["goto", Vector2(-2.6, -2.45), true],
	["use"],
	# Push the crate east, through the inner door and onto the pedal.
	["goto", Vector2(-3.2, 1.5)],
	["goto", Vector2(1.66, 1.5), false, false],
	# Back into the lab, and shut the inner door behind the crate.
	["goto", Vector2(1.2, 2.3)],
	["goto", Vector2(-0.6, 1.6)],
	["goto", Vector2(-2.6, -2.2)],
	["goto", Vector2(-2.6, -2.45), true],
	["use"],
	# Over the bench into the airlock.
	["goto", Vector2(-1.0, -2.2)],
	["goto", Vector2(0.0, -2.2)],
	["goto", Vector2(0.5, -2.2)],
	["goto", Vector2(2.2, -2.2)],
	# The outer door stays shut: the pressure. The wheel in the airlock only
	# swaps the fans round.
	["wait", 2.8],
	["goto", Vector2(1.9, 0.1)],
	["goto", Vector2(1.6, 0.1), true],
	["use"],
	["wait", 1.2],
	# Back over the bench, and shut the mains: both sides low.
	["goto", Vector2(2.2, -0.6)],
	["goto", Vector2(2.2, -2.2)],
	["goto", Vector2(0.5, -2.2)],
	["goto", Vector2(-1.0, -2.2)],
	["goto", Vector2(-1.4, -2.05)],
	["goto", Vector2(-1.4, -2.2), true],
	["use"],
	# Over the bench again, and out of the outer door.
	["goto", Vector2(-1.0, -2.2)],
	["goto", Vector2(0.0, -2.2)],
	["goto", Vector2(0.5, -2.2)],
	["goto", Vector2(2.2, -2.2)],
	["goto", Vector2(4.0, -1.5)],
	["goto", Vector2(6.5, -1.5)],
	["wait", 3.0],
]


func _ready() -> void:
	super()
	$CrateButton.pressed.connect($Crate.reset)
