extends Shift
## A second shift at Clever Clogs AI: sign for a parcel (N2-A). The design is
## docs/puzzles/clever-clogs-2.md. A plain room, to be played before any art
## is made for it: goods-in on the left, the cold room behind glass on the
## right, a belt through a hatch too low for the temp, and a door that is
## open while the parcel is on the scale.

## Where the glass wall between the two rooms stands.
const WALL_X: float = -1.0
## Where the cold room's button puts the parcel: on the belt's end there.
const BELT_END: Vector3 = Vector3(1.2, 0.0, -1.2)

## The solution from the design page, as Autopilot steps. The test plays it.
const SOLUTION: Array[Array] = [
	["wait", 0.6],
	# Push the parcel onto the end of the belt, over the scale: the door opens.
	["goto", Vector2(-5.6, -1.2)],
	["goto", Vector2(-3.14, -1.2), false, false],
	# Take the plug from the reel and put it on the belt, ahead of the parcel.
	["goto", Vector2(-3.2, -2.3)],
	["goto", Vector2(-2.3, -2.3), true],
	["use"],
	["goto", Vector2(-1.55, -2.2)],
	["goto", Vector2(-1.55, -1.95), true],
	["use"],
	# Round the pallets and through the door.
	["goto", Vector2(-3.9, -0.5)],
	["goto", Vector2(-3.9, 2.0)],
	["goto", Vector2(-2.0, 2.8)],
	["goto", Vector2(0.4, 2.8)],
	# Start the belt: the plug comes through the hatch, and the parcel after it.
	["goto", Vector2(0.4, -2.4)],
	["goto", Vector2(-0.45, -2.75), true],
	["use"],
	["wait", 4.0],
	# Stop it again. The plug goes in the rig's socket.
	["use"],
	["wait", 0.8],
	["goto", Vector2(1.75, -2.0), true],
	["use"],
	["goto", Vector2(1.3, -2.75), true],
	["use"],
	# Push the parcel along to the cabinet, climb it, and take the fuse.
	["goto", Vector2(0.2, -2.0)],
	["goto", Vector2(0.2, -1.2), true],
	["goto", Vector2(5.4, -1.2), false, false],
	["goto", Vector2(6.0, -1.2)],
	["goto", Vector2(6.0, -2.5)],
	["goto", Vector2(6.1, -2.9), true],
	["use"],
	# Down, and put the fuse in the rig's fuse box.
	["goto", Vector2(4.9, -2.2)],
	["goto", Vector2(2.25, -2.3)],
	["goto", Vector2(2.25, -2.75), true],
	["use"],
	# Take hold of the parcel and pull it back onto the loading plate.
	["goto", Vector2(5.2, -0.2)],
	["goto", Vector2(6.04, -0.2)],
	["goto", Vector2(6.04, -0.5), true],
	["use"],
	["move", Vector2(0.0, 1.0), 2.4],
	["use"],
	# The rig runs, and the way out opens.
	["wait", 3.0],
	["goto", Vector2(5.2, 2.6)],
	["goto", Vector2(7.9, 2.6)],
	["wait", 3.0],
]
## What a player tries first: stand on the scale, then run for the door.
const RUN_FOR_IT: Array[Array] = [
	["goto", Vector2(-2.9, -0.4)],
	["goto", Vector2(-2.9, -1.2)],
	["wait", 1.0],
	["goto", Vector2(-3.9, -0.5)],
	["goto", Vector2(-3.9, 2.0)],
	["goto", Vector2(-2.0, 2.8)],
	["goto", Vector2(0.4, 2.8)],
]
## And second: the plug carried round to the door.
const PLUG_BY_THE_DOOR: Array[Array] = [
	["goto", Vector2(-3.2, -2.3)],
	["goto", Vector2(-2.3, -2.3), true],
	["use"],
	["goto", Vector2(-3.9, -0.5)],
	["goto", Vector2(-3.9, 2.0)],
	["goto", Vector2(-2.0, 2.8)],
	["goto", Vector2(0.4, 2.8)],
]


func _ready() -> void:
	$Arrived.add_input(self)
	super()
	$GoodsButton.pressed.connect($Parcel.reset)
	$ColdButton.pressed.connect($Parcel.send.bind(BELT_END))


func _physics_process(_delta: float) -> void:
	$Arrived.set_input(self, $Parcel.position.x > WALL_X + 0.5)
