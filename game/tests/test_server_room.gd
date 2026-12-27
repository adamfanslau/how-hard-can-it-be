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
	Progress.pretend(0)
	assert_true(await play_solution(), "the scripted run reached its last step")
	assert_true((part("FuseBox") as Socket).is_on(), "the fuse is in")
	assert_true((part("Breaker") as Lever).is_on(), "the breaker is on")
	assert_true((part("CoolingPedal") as PressurePlate).is_on(), "the pedal is held down")
	assert_true((part("Rack") as Machine).is_on(), "the rack is running")
	assert_eq((part("Cable") as Cable).bends(), 0, "the cable is off the water cooler")
	assert_true((part("DoorSocket") as PlugSocket).is_on(), "the door is plugged in")
	assert_true((part("ExitDoor") as Door).is_on(), "the door is open")
	assert_true((part("Tracker") as MissionTracker).is_complete(), "the shift is complete")
	assert_ne((part("Hud") as Hud).second_note_text(), "", "the second note came")
	assert_true(Progress.is_done(Shift.ORDER[0]), "and the shift is written into the week")
	assert_eq(Progress.today(), 1, "which makes the second shift today's")
	Progress.pretend(0)


func test_the_cable_starts_twice_round_the_water_cooler() -> void:
	var cable: Cable = part("Cable")
	assert_eq(cable.bends(), 8, "two turns of four corners")
	assert_lt(cable.used(cable.plug.global_position), cable.length, "and it is not tight")
	assert_false(cable.is_on(), "it is dead while the rack is off")


func test_the_plug_taken_straight_to_the_door_does_not_reach() -> void:
	var steps: Array[Array] = []
	steps.assign(_level.get("STRAIGHT_THERE"))
	assert_true(await play(steps), "the scripted run reached its last step")
	var socket: PlugSocket = part("DoorSocket")
	assert_null(socket.item, "nothing went into the socket")
	assert_true(_hero.carrying is Plug, "the temp still has the plug")
	assert_gt(_hero.position.distance_to(socket.global_position), 1.6, "held back short of it")
	assert_true((part("Cable") as Cable).is_taut(), "by a cable pulled tight")
	assert_gt((part("Cable") as Cable).bends(), 6, "the cable is still round the water cooler")


func test_the_second_note_waits_for_the_rack() -> void:
	var hud: Hud = part("Hud")
	var tracker: MissionTracker = part("Tracker")
	assert_false(hud.is_listed(3), "the door's job is not on the list yet")
	assert_false(tracker.is_second())
	assert_eq(hud.second_note_text(), "")
	watch_signals(tracker)
	for wire: String in ["WireFuse", "WireBreaker", "WireCooling"]:
		(part("Rack") as Machine).set_input(part(wire), true)
	await wait_seconds(Machine.START_SECONDS + 0.5)
	assert_signal_emitted(tracker, "second_stage")
	assert_true(hud.is_listed(3), "the door's job is on the list")
	assert_ne(hud.second_note_text(), "", "and the note says why")
	assert_false(tracker.is_complete())
