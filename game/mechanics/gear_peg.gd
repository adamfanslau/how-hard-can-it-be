class_name GearPeg
extends Interactable
## A peg on a gear board, for one gear. The board makes its pegs. The node
## stands on the floor in front of the board, below the peg itself, so that
## the hero can get to it.

## Where on the board the peg is: metres right of its middle, and up.
var at: Vector2
var board: GearBoard
var gear: Gear
## How far to the side of the peg this node stands, in metres: a board may
## spread its pegs' places on the floor.
var stand: float = 0.0

var _slot: Node3D


func _ready() -> void:
	reach = 0.95
	var pin: Node3D = Kit.model("peg")
	pin.position = Vector3(-stand, at.y, -GearBoard.STAND_OFF + GearBoard.FACE)
	add_child(pin)
	# A gear lies flat in the hands; on the peg it faces the room.
	_slot = Node3D.new()
	_slot.position = pin.position + Vector3(0.0, 0.0, 0.03)
	_slot.rotation.x = PI / 2.0
	add_child(_slot)


func can_interact(hero: Hero) -> bool:
	if not enabled:
		return false
	if gear == null:
		return hero.carrying is Gear
	return hero.carrying == null


func prompt_for(hero: Hero) -> String:
	if gear:
		return "Take the gear off"
	if not board.fits(self, hero.carrying as Gear):
		return "The gear will not fit here"
	return "Hang the gear"


func interact(hero: Hero) -> void:
	hero.look_towards(global_position + Vector3(-stand, 0.0, -1.0))
	if gear:
		var taken: Gear = gear
		gear = null
		taken.wheel.rotation = Vector3.ZERO
		hero.pick_up(taken, true)
		Sfx.play(&"gear_off")
	elif not board.fits(self, hero.carrying as Gear):
		Sfx.play(&"gears_jam")
		hero.bubble(&"question", 1.0)
		return
	else:
		hang(hero.take_carried() as Gear)
		Sfx.play(&"gear_on")
	board.rework()


## Puts a gear on the peg without anyone carrying it there.
func hang(a_gear: Gear) -> void:
	gear = a_gear
	gear.enabled = false
	gear.loose = false
	gear.reparent(_slot, false)
	gear.transform = Transform3D.IDENTITY
