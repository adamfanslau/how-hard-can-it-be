class_name Valve
extends Powered
## A valve on a pipe, with a wheel the hero turns. Open, it lets through what
## its inputs bring (pipes are its inputs; with none, it is on the mains and
## always has something to let through). Closed, it sends the same out of its
## side branch instead: the child `Branch`, for a pipe to start from. A valve
## that is only ever opened and shut leaves the branch unused.

## Seconds into the hero's clip at which the valve has turned.
const TURN_MOMENT: float = 0.55
## Where pipes join it, measured from its foot: the way in, the way out, and
## the branch at the back.
const IN: Vector3 = Vector3(-0.34, 0.55, 0.0)
const OUT: Vector3 = Vector3(0.34, 0.55, 0.0)
const BRANCH: Vector3 = Vector3(0.0, 0.55, -0.28)
const DIVERTER_COLOUR: Color = Color("f7c948")

@export var open: bool = false
## A diverter has no shut position: its arrow shows where the flow goes, and
## stays yellow.
@export var diverter: bool = false

## What comes out of the side while the valve is closed.
var branch: Port
## Where the hero stands to turn it.
var wheel: Handle

var _wheel: Node3D
var _arrow: Node3D
var _lamp: StandardMaterial3D
var _turning: bool = false


func _init() -> void:
	branch = Port.new()
	branch.name = "Branch"
	branch.position = BRANCH
	add_child(branch)


func _ready() -> void:
	add_child(Kit.blocker(Vector3(0.6, 0.8, 0.36), Vector3(0.0, 0.4, 0.0)))
	var model: Node3D = Kit.model("valve")
	add_child(model)
	_wheel = Kit.pivot(model, ["wheel"], Vector3(0.0, 0.55, 0.24))
	_arrow = Kit.pivot(model, ["arrow"])
	# The arrow is the lamp: green open, red shut. A diverter's stays yellow.
	_lamp = Kit.lamp(model, "arrow", DIVERTER_COLOUR)
	wheel = Handle.new()
	wheel.reach = 1.2
	wheel.position = Vector3(0.0, 0.0, 0.3)
	wheel.usable = func(hero: Hero) -> bool: return hero.carrying == null and not _turning
	wheel.words = _prompt
	wheel.used.connect(turn)
	add_child(wheel)
	_show(false)
	_update.call_deferred()


func _prompt(_hero: Hero) -> String:
	if diverter:
		return "Turn the valve"
	return "Close the valve" if open else "Open the valve"


func is_turning() -> bool:
	return _turning


## True while something arrives at the valve to be let through.
func is_fed() -> bool:
	return _inputs.is_empty() or is_powered()


## The hero turns the wheel; the valve changes over part-way through.
func turn(hero: Hero) -> void:
	if _turning or not hero.emote(&"PullLever", &"Determined"):
		return
	hero.look_towards(global_position)
	_turning = true
	Sfx.play(&"valve_turn")
	var spin: Tween = create_tween()
	var by: float = -TAU * 0.75 if open else TAU * 0.75
	spin.tween_property(_wheel, "rotation:z", _wheel.rotation.z + by, TURN_MOMENT + 0.2)
	await get_tree().create_timer(TURN_MOMENT).timeout
	_turning = false
	set_open(not open)


func set_open(value: bool) -> void:
	open = value
	_show(true)
	_update()


func _power_changed(_now_on: bool) -> void:
	_update()


func _update() -> void:
	var was: bool = is_on() or branch.is_on()
	_set_on(is_fed() and open)
	branch.set_on(is_fed() and not open and diverter)
	if (is_on() or branch.is_on()) and not was and Sfx.settled():
		Sfx.play(&"flow")


func _show(animated: bool) -> void:
	if not diverter:
		Kit.shine(_lamp, Lever.ON_COLOUR if open else Lever.OFF_COLOUR)
	# In line with the pipe is open, as on a real valve; across it is shut,
	# or on a diverter points at the branch.
	var angle: float = 0.0 if open else PI / 2.0
	if animated:
		create_tween().tween_property(_arrow, "rotation:y", angle, 0.25)
	else:
		_arrow.rotation.y = angle
