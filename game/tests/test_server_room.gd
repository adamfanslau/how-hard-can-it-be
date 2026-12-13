extends GutTest
## Plays the first puzzle room from start to finish with scripted input, to
## prove that the solution in docs/puzzles/server-room.md works.

const LEVEL: PackedScene = preload("res://levels/server_room.tscn")
## The solution takes about a minute of game time; run it faster than that.
const SPEED: float = 8.0

var _level: Node3D


func before_each() -> void:
	_level = LEVEL.instantiate()
	add_child_autofree(_level)
	await wait_physics_frames(3)


func after_each() -> void:
	Autopilot.fast_forward(1.0)


func test_room_starts_locked_and_unsolved() -> void:
	var tracker: MissionTracker = _level.get_node("Tracker")
	assert_false(tracker.is_complete(), "the shift is not complete at the start")
	assert_false((_level.get_node("Rack") as Machine).is_on(), "the rack is off")
	assert_false((_level.get_node("ExitDoor") as Door).is_on(), "the door is shut")
	assert_eq(
		(_level.get_node("Rack") as Machine).inputs_on(), Vector2i(0, 3), "three inputs, none on"
	)


func test_solution_completes_the_shift() -> void:
	var hero: Hero = _level.get_node("Hero")
	var tracker: MissionTracker = _level.get_node("Tracker")
	var steps: Array[Array] = []
	steps.assign(_level.get("SOLUTION"))
	var pilot: Autopilot = Autopilot.steer(hero, steps)
	Autopilot.fast_forward(SPEED)
	var waited: int = 0
	while not pilot.is_finished() and waited < 90 * 60:
		await wait_physics_frames(60)
		waited += 60
	Autopilot.fast_forward(1.0)
	assert_true(pilot.is_finished(), "the scripted run reached its last step")
	assert_true((_level.get_node("FuseBox") as Socket).is_on(), "the fuse is in")
	assert_true((_level.get_node("Breaker") as Lever).is_on(), "the breaker is on")
	assert_true(
		(_level.get_node("CoolingPedal") as PressurePlate).is_on(), "the pedal is held down"
	)
	assert_true((_level.get_node("Rack") as Machine).is_on(), "the rack is running")
	assert_true((_level.get_node("ExitDoor") as Door).is_on(), "the door is open")
	assert_true(tracker.is_complete(), "the shift is complete")
	gut.p("hero ended at %s after %d seconds of play" % [hero.position, waited / 60])
