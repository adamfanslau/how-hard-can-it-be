extends Shift
## Shift 3: the dish. The design is docs/puzzles/dish.md.
## The parts are wired together by the Wire nodes in the scene.

## The solution from the design page, as Autopilot steps. The test plays it.
const SOLUTION: Array[Array] = [
	["wait", 0.6],
	# Push the crate north, then east onto the lift, up against the deck.
	["goto", Vector2(-2.5, 1.6)],
	["goto", Vector2(-2.5, -1.56), false, false],
	["goto", Vector2(-3.4, -1.5)],
	["goto", Vector2(-3.4, -2.2), true],
	["goto", Vector2(0.46, -2.2), false, false],
	# From the lift's edge, pull the lift handle and ride up with the crate.
	["goto", Vector2(-0.25, -2.95)],
	["use"],
	["wait", 2.4],
	# Push the crate off the lift, along the deck and onto the brake pedal.
	["goto", Vector2(0.3, -2.2)],
	["goto", Vector2(2.06, -2.2), false, false],
	# Down off the deck, and take the fuse out of the lift's fuse box.
	["goto", Vector2(1.9, -0.6)],
	["goto", Vector2(0.9, 0.9), false, false],
	["goto", Vector2(-4.05, -2.6)],
	["use"],
	# Carry it up the stairs and put it in the dish's fuse box.
	["goto", Vector2(1.7, 0.8)],
	["goto", Vector2(2.8, 0.8)],
	["goto", Vector2(3.8, 0.8)],
	["goto", Vector2(3.8, -0.6)],
	["goto", Vector2(4.75, -1.3)],
	["use"],
	# Round the crate to the start handle, and pull it.
	["goto", Vector2(3.4, -1.2)],
	["goto", Vector2(1.95, -1.4)],
	["goto", Vector2(1.95, -2.9)],
	["use"],
	# The dish runs, and the door stays shut: it has to point up. Take the big
	# gear off the table by the rail,
	["wait", 3.0],
	["goto", Vector2(1.95, -1.4)],
	["goto", Vector2(3.4, -1.2)],
	["goto", Vector2(4.45, -0.4)],
	["use"],
	# carry it down off the deck, and hang it on the low peg, by itself.
	["goto", Vector2(1.9, -0.6)],
	["goto", Vector2(0.9, 0.9), false, false],
	["goto", Vector2(-2.6, -2.2)],
	["goto", Vector2(-2.6, -2.4), true],
	["use"],
	["wait", 2.0],
	# Out of the door.
	["goto", Vector2(1.9, 1.9)],
	["goto", Vector2(5.0, 2.0)],
	["goto", Vector2(7.0, 2.0)],
	["wait", 3.0],
]

## How far the dish's head tips from where it rests, in degrees: straight up
## at the sky, and down at the car park.
const UP: float = -38.0
const DOWN: float = 80.0


func _ready() -> void:
	super()
	$CrateButton.pressed.connect($Crate.reset)
	# The dish follows its wheel, and stays where it is while that stands still.
	$GearBoard.state_changed.connect(_on_gears_changed)
	$GearBoard.backwards.connect($Dish.tip.bind(DOWN))


func _on_gears_changed(right: bool) -> void:
	if right:
		$Dish.tip(UP)
