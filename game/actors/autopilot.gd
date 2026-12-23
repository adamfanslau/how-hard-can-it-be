class_name Autopilot
extends Node
## Steers a hero through a list of steps instead of the player: for tests and
## for recorded demos. It assumes the camera has not been turned, so the
## floor's x and z are the stick's x and y.
##
## A step is one of:
##   ["wait", seconds]
##   ["goto", place on the floor (x, z), walk?, jump when blocked?]
##   ["jump", seconds to hold the button]
##   ["move", the stick (x, y), seconds to hold it there, seconds of jump at the start]
##   ["use"]                                  press the interact key
##   ["emote", clip, expression, seconds]

signal finished

const ARRIVED: float = 0.1
const GOTO_LIMIT: float = 9.0

var hero: Hero
var steps: Array[Array] = []
var repeat: bool = false

var _index: int = -1
var _left: float = 0.0
var _press_use: bool = false
var _done: bool = false


static func steer(a_hero: Hero, some_steps: Array[Array], again: bool = false) -> Autopilot:
	var pilot: Autopilot = Autopilot.new()
	pilot.hero = a_hero
	pilot.steps = some_steps
	pilot.repeat = again
	a_hero.autopilot = pilot.read
	a_hero.add_child(pilot)
	return pilot


func is_finished() -> bool:
	return _done


## Runs the whole game `times` faster without changing the physics step, so a
## fast run plays out exactly like a normal one. Pass 1.0 to go back to normal.
static func fast_forward(times: float) -> void:
	Engine.time_scale = times
	Engine.physics_ticks_per_second = roundi(60.0 * times)
	Engine.max_physics_steps_per_frame = maxi(8, roundi(8.0 * times))


func _physics_process(delta: float) -> void:
	if _done or steps.is_empty():
		return
	_left -= delta
	if _index >= 0 and not _step_over():
		return
	_index += 1
	if _index >= steps.size():
		if not repeat:
			_done = true
			finished.emit()
			return
		_index = 0
	var step: Array = steps[_index]
	match step[0]:
		"goto":
			_left = GOTO_LIMIT
		"use":
			_left = 0.25
			_press_use = true
		"emote":
			_left = step[3]
			hero.emote(step[1], step[2])
		"move":
			_left = step[2]
		_:
			_left = step[1]


## The hero's input for this moment.
func read() -> Dictionary:
	var input: Dictionary = {"move": Vector2.ZERO, "jump": false, "walk": false, "interact": false}
	if _done or _index < 0 or _index >= steps.size():
		return input
	var step: Array = steps[_index]
	match step[0]:
		"goto":
			input.move = _to(step[1]).normalized()
			input.walk = step.size() > 2 and step[2]
			var hops: bool = step.size() < 4 or step[3]
			# Hold the button all the way up: a tap is only a short hop.
			input.jump = (
				hops and hero.is_on_wall() and (hero.is_on_floor() or hero.velocity.y > 0.0)
			)
		"jump":
			input.jump = true
		"move":
			input.move = step[1]
			input.jump = step.size() > 3 and step[2] - _left < step[3]
		"use":
			input.interact = _press_use
			_press_use = false
	return input


func _step_over() -> bool:
	var step: Array = steps[_index]
	match step[0]:
		"goto":
			return _to(step[1]).length() < ARRIVED or _left <= 0.0
		"use":
			return _left <= 0.0 and not hero.is_busy()
	return _left <= 0.0


func _to(place: Vector2) -> Vector2:
	return place - Vector2(hero.position.x, hero.position.z)
