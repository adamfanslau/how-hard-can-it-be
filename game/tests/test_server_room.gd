extends "res://tests/shift_test.gd"
## Plays the first puzzle room from start to finish with scripted input, to
## prove that the solution in docs/puzzles/server-room.md works.

const LEVEL: PackedScene = preload("res://levels/server_room.tscn")


func before_each() -> void:
	await load_level(LEVEL)


func test_room_starts_locked_and_unsolved() -> void:
	var tracker: MissionTracker = part("Tracker")
	assert_false(tracker.is_complete(), "the shift is not complete at the start")
	assert_false((part("Rack") as Machine).is_on(), "the rack is off")
	assert_false((part("ExitDoor") as Door).is_on(), "the door is shut")
	assert_eq((part("Rack") as Machine).inputs_on(), Vector2i(0, 3), "three inputs, none on")


func test_solution_completes_the_shift() -> void:
	assert_true(await play_solution(), "the scripted run reached its last step")
	assert_true((part("FuseBox") as Socket).is_on(), "the fuse is in")
	assert_true((part("Breaker") as Lever).is_on(), "the breaker is on")
	assert_true((part("CoolingPedal") as PressurePlate).is_on(), "the pedal is held down")
	assert_true((part("Rack") as Machine).is_on(), "the rack is running")
	assert_true((part("ExitDoor") as Door).is_on(), "the door is open")
	assert_true((part("Tracker") as MissionTracker).is_complete(), "the shift is complete")
