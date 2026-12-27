class_name GearBoard
extends Powered
## A board on the wall with a motor's gear, a last gear that has something
## to turn, and pegs between them. The hero hangs gears on the pegs. Two
## gears turn each other when they just touch, each the opposite way to the
## other, so the last gear's direction depends on how many are in the row.
## The board is on while its last gear turns the way its arrow shows.
##
## The motor runs while the board's inputs are on; with none, always. Its
## gear turns clockwise, seen from the room. Places on the board are metres
## right of its middle, and up from the floor.

## The last gear turns, but against its arrow.
signal backwards

## How far in front of the board's own middle its face is, and how far in
## front of the wall side a peg's place on the floor is.
const FACE: float = 0.04
const STAND_OFF: float = 0.55
## How fast the motor's gear turns, in radians a second.
const SPEED: float = 1.5
## How near to touching two gears have to be to turn each other, and how
## much less than touching is still not in each other's way, in metres.
const SLACK: float = 0.025
const WRONG_COLOUR: Color = Color("f7c948")
## How wide the model's panel is.
const MODEL_WIDTH: float = 3.2

## How wide the panel is, in metres. The model is drawn narrower or wider.
@export var width: float = 3.2
## Pegs close together are hard to choose between: the places on the floor
## from which they are used are this many times further apart than the pegs.
@export var stand_spread: float = 1.0
@export var drive_at: Vector2 = Vector2(-0.9, 0.9)
@export var drive_size: Gear.Size = Gear.Size.MEDIUM
@export var goal_at: Vector2 = Vector2(0.9, 0.9)
@export var goal_size: Gear.Size = Gear.Size.MEDIUM
## Which way the last gear has to turn, seen from the room.
@export var goal_clockwise: bool = true
@export var pegs: PackedVector2Array = PackedVector2Array()
## Gears in the level that hang on the pegs when the shift starts: one path
## for each peg, in order, empty for a bare peg.
@export var hung: Array[NodePath] = []

var _pegs: Array[GearPeg] = []
var _drive: Gear
var _goal: Gear
var _drive_lamp: StandardMaterial3D
var _goal_lamp: StandardMaterial3D
var _run: AudioStreamPlayer
## Each gear that turns, with the one that turns it: [gear, place, its
## driver's index in this list or -1, the way it turns].
var _train: Array[Array] = []
var _jammed: bool = false
var _wrong: bool = false
var _angle: float = 0.0
var _shake: float = 0.0


func _ready() -> void:
	add_child(Kit.blocker(Vector3(width + 0.1, 1.9, 0.2), Vector3(0.0, 0.95, 0.0)))
	# A board drawn at this width if there is one, or the usual one squeezed.
	var drawn: String = "gear_board_%d" % roundi(width * 10.0)
	var panel: Node3D
	if ResourceLoader.exists(Kit.MODELS % drawn):
		panel = Kit.model(drawn)
	else:
		panel = Kit.model("gear_board")
		panel.scale.x = width / MODEL_WIDTH
	add_child(panel)
	_drive = _fixed("gear_drive", drive_at, drive_size)
	_goal = _fixed("gear_goal", goal_at, goal_size)
	_drive_lamp = Kit.lamp(_drive.get_parent().get_parent(), "lamp", Lever.OFF_COLOUR)
	var plate: Node3D = _goal.get_parent().get_parent()
	_goal_lamp = Kit.lamp(plate, "lamp", Lever.OFF_COLOUR)
	if not goal_clockwise:
		# Turned about its own upright the arrow points the other way round.
		Kit.pivot(plate, ["arrow"], Vector3(0.0, 0.0, 0.02)).rotation.y = PI
	for index: int in pegs.size():
		var peg: GearPeg = GearPeg.new()
		peg.name = "Peg%d" % index
		peg.at = pegs[index]
		peg.board = self
		peg.stand = pegs[index].x * (stand_spread - 1.0)
		peg.position = Vector3(pegs[index].x * stand_spread, 0.0, STAND_OFF)
		add_child(peg)
		_pegs.append(peg)
	_run = Sfx.loop(&"gears_turn", self)
	_hang_first.call_deferred()


## The peg at a place in the board's list.
func peg(index: int) -> GearPeg:
	return _pegs[index]


## True while the gears turn.
func is_turning() -> bool:
	return not _train.is_empty() and not _jammed and _has_power()


## True if two gears that touch would have to turn the same way: nothing moves.
func is_jammed() -> bool:
	return _jammed


## True while the last gear turns against its arrow.
func is_backwards() -> bool:
	return _wrong


## True if `gear` could hang on `peg` without being in another gear's way.
func fits(a_peg: GearPeg, gear: Gear) -> bool:
	if gear == null:
		return false
	for other: Array in _places():
		if other[0] == a_peg.gear:
			continue
		var apart: float = (other[1] as Vector2).distance_to(a_peg.at)
		if apart < gear.radius() + (other[0] as Gear).radius() - SLACK:
			return false
	return true


## Works out afresh which gears turn, and which way. A peg calls it when a
## gear goes on or comes off.
func rework() -> void:
	var places: Array[Array] = _places()
	_train = [[_drive, drive_at, -1, 1.0]]
	_jammed = false
	var way: Dictionary = {_drive: 1.0}
	var next: int = 0
	while next < _train.size():
		var from: Array = _train[next]
		for other: Array in places:
			var gear: Gear = other[0]
			var apart: float = (other[1] as Vector2).distance_to(from[1])
			if gear == from[0] or absf(apart - gear.radius() - (from[0] as Gear).radius()) > SLACK:
				continue
			if way.has(gear):
				_jammed = _jammed or way[gear] == from[3]
				continue
			way[gear] = -(from[3] as float)
			_train.append([gear, other[1], next, way[gear]])
		next += 1
	var was_wrong: bool = _wrong
	var was_jammed: bool = _shake > 0.0
	var reached: bool = way.has(_goal) and not _jammed and _has_power()
	var right: bool = reached and (way[_goal] > 0.0) == goal_clockwise
	_wrong = reached and not right
	_set_on(right)
	Kit.shine(_drive_lamp, Lever.ON_COLOUR if _has_power() else Lever.OFF_COLOUR)
	var colour: Color = Lever.ON_COLOUR if right else Lever.OFF_COLOUR
	Kit.shine(_goal_lamp, WRONG_COLOUR if _wrong else colour)
	# The motor's own gear turns quietly: the ticking is of teeth on teeth.
	var ticking: bool = is_turning() and _train.size() > 1
	if _run.playing != ticking:
		_run.playing = ticking
	if _jammed and _has_power():
		_shake = 0.6
		if not was_jammed:
			Sfx.play(&"gears_jam")
	if _wrong and not was_wrong:
		backwards.emit()


func _power_changed(_now_on: bool) -> void:
	rework()


func _has_power() -> bool:
	return _inputs.is_empty() or is_powered()


func _process(delta: float) -> void:
	_shake = maxf(_shake - delta, 0.0)
	if is_turning():
		_angle += SPEED * delta
	for index: int in _train.size():
		var entry: Array = _train[index]
		var gear: Gear = entry[0]
		# Clockwise from the room is a turn the negative way about the peg.
		var turn: float = -_angle
		if index > 0:
			var driver: Array = _train[entry[2]]
			var from: Gear = driver[0]
			var towards: float = ((entry[1] as Vector2) - (driver[1] as Vector2)).angle()
			# A tooth of one sits in a gap of the other where they touch.
			var phase: float = (towards - from.wheel.rotation.y) * from.teeth() / TAU
			turn = towards + PI - (0.5 - phase) * TAU / gear.teeth()
		if _jammed:
			turn += sin(_shake * 50.0) * 0.04 * minf(_shake * 4.0, 1.0)
		gear.wheel.rotation.y = turn


## Every gear on the board with its place: the two that are fixed, and those
## on pegs.
func _places() -> Array[Array]:
	var result: Array[Array] = [[_drive, drive_at], [_goal, goal_at]]
	for a_peg: GearPeg in _pegs:
		if a_peg.gear:
			result.append([a_peg.gear, a_peg.at])
	return result


## A gear that belongs to the board, on a plate of its own.
func _fixed(plate_model: String, at: Vector2, size: Gear.Size) -> Gear:
	var plate: Node3D = Kit.model(plate_model)
	plate.position = Vector3(at.x, at.y, FACE)
	add_child(plate)
	var slot: Node3D = Node3D.new()
	slot.position = Vector3(0.0, 0.0, 0.03)
	slot.rotation.x = PI / 2.0
	plate.add_child(slot)
	var gear: Gear = Gear.new()
	gear.size = size
	gear.enabled = false
	gear.loose = false
	slot.add_child(gear)
	return gear


func _hang_first() -> void:
	for index: int in mini(hung.size(), _pegs.size()):
		if not hung[index].is_empty():
			_pegs[index].hang(get_node(hung[index]) as Gear)
	rework()
