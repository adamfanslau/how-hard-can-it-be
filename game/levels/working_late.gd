extends Shift
## A third shift at Clever Clogs AI: working late (N3-A). The design is
## docs/puzzles/clever-clogs-3.md. A plain room, to be played before any art
## is made for it: the server corner on the left, the office with the way out
## on the right, and an assistant that switches a room off when nobody is in
## it. Somebody is the temp, or anything heavy on the room's desk mat.

const CARDBOARD: Color = Color("c9a06a")
const PRINT: Color = Color("f2705c")

## The solution from the design page, as Autopilot steps. The test plays it.
const SOLUTION: Array[Array] = [
	["wait", 0.6],
	# Carry the plug from the office to the rack. The reel dies on the way.
	["goto", Vector2(3.5, -1.2)],
	["goto", Vector2(1.3, -2.2)],
	["goto", Vector2(0.9, -2.3), true],
	["use"],
	["goto", Vector2(-0.9, 1.5)],
	["goto", Vector2(-2.0, 1.5)],
	["goto", Vector2(-2.0, -2.3)],
	["goto", Vector2(-2.4, -2.75), true],
	["use"],
	# Push the crate onto the cooling pedal, and pull the handle: a cough.
	["goto", Vector2(-5.8, -2.2)],
	["goto", Vector2(-5.8, -1.0), true],
	["goto", Vector2(-4.84, -1.0), false, false],
	["goto", Vector2(-5.95, -2.3)],
	["goto", Vector2(-5.95, -2.75), true],
	["use"],
	["wait", 2.0],
	# Back to the office. Push cardboard Gary south, then west onto the mat.
	["goto", Vector2(-2.0, -2.0)],
	["goto", Vector2(-2.0, 1.5)],
	["goto", Vector2(-0.9, 1.5)],
	["goto", Vector2(4.3, -2.9)],
	["goto", Vector2(5.2, -3.0), true],
	["goto", Vector2(5.2, 0.86), false, false],
	["goto", Vector2(5.2, 0.5)],
	["goto", Vector2(6.1, 0.5)],
	["goto", Vector2(6.1, 1.5), true],
	["goto", Vector2(2.64, 1.5), false, false],
	["wait", 1.0],
	# Into the server corner: with Gary at a desk, the rack runs.
	["goto", Vector2(2.7, 2.5)],
	["goto", Vector2(1.0, 2.5)],
	["goto", Vector2(-0.9, 1.5)],
	["goto", Vector2(-2.4, 1.5)],
	["wait", 3.4],
	# Towards the way out, and the rack stops: nobody is in its room.
	["goto", Vector2(-0.6, 1.5)],
	["wait", 1.6],
	# So Gary goes through the doorway, onto the server corner's mat.
	["goto", Vector2(1.0, 2.5)],
	["goto", Vector2(2.7, 2.5)],
	["goto", Vector2(2.7, 1.5), true],
	["goto", Vector2(-2.56, 1.5), false, false],
	# The temp is the somebody in the office. The rack runs; out of the door.
	["goto", Vector2(-0.9, 1.5)],
	["goto", Vector2(4.0, 2.6)],
	["wait", 3.2],
	["goto", Vector2(5.6, 2.6)],
	["goto", Vector2(7.9, 2.6)],
	["wait", 3.0],
]


func _ready() -> void:
	# Cardboard Gary: a crate with a cut-out standing on it.
	$Gary.add_child(Greybox.box(Vector3(0.56, 0.95, 0.05), CARDBOARD, Vector3(0.0, 1.075, 0.0)))
	$Gary.add_child(Greybox.box(Vector3(0.44, 0.42, 0.05), CARDBOARD, Vector3(0.0, 1.76, 0.0)))
	$Gary.add_child(Greybox.box(Vector3(0.3, 0.1, 0.06), PRINT, Vector3(0.0, 1.7, 0.0)))
	$Plugged.add_input(self)
	super()
	$CrateButton.pressed.connect($Crate.reset)
	$GaryButton.pressed.connect($Gary.reset)


func _physics_process(_delta: float) -> void:
	# The job is ticked by the plug being in, whether or not its reel is live.
	$Plugged.set_input(self, $RackSocket.item != null)
