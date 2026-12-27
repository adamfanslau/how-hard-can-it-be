extends "res://tests/shift_test.gd"
## Plays the working-late room (N3-A, docs/puzzles/clever-clogs-3.md) from
## start to finish with scripted input, and checks what a player tries first.

const LEVEL: PackedScene = preload("res://levels/working_late.tscn")


func before_each() -> void:
	await load_level(LEVEL)


func test_room_starts_with_the_office_on_and_the_corner_off() -> void:
	assert_false((part("Tracker") as MissionTracker).is_complete())
	assert_true((part("OfficeEye") as Presence).is_on(), "the temp is in the office")
	assert_false((part("CornerEye") as Presence).is_on(), "nobody is in the server corner")
	assert_eq((part("CornerEye") as Presence).line(), "Nobody in the server corner. Lights off!")
	assert_true((part("Cable") as Cable).is_on(), "the reel is live while the office is on")
	assert_eq((part("Rack") as Machine).inputs_on(), Vector2i(0, 4), "four inputs, none on")
	assert_false((part("ExitDoor") as Door).is_on(), "the way out is shut")


func test_solution_completes_the_shift() -> void:
	assert_true(await play_solution(), "the scripted run reached its last step")
	assert_true((part("Rack") as Machine).is_on(), "the rack is running")
	assert_true((part("CornerMat") as PressurePlate).is_on(), "Gary is on the corner's mat")
	assert_true((part("CoolingPedal") as PressurePlate).is_on(), "the crate is on the pedal")
	assert_true((part("ExitDoor") as Door).is_on(), "the way out is open")
	assert_true((part("Tracker") as MissionTracker).is_complete(), "the shift is complete")


func test_by_the_book_the_rack_only_coughs() -> void:
	var rack: Machine = part("Rack")
	watch_signals(rack)
	assert_true(await play(_as_far_as(2.0)), "the run was played to its end")
	assert_not_null((part("RackSocket") as PlugSocket).item, "the plug is in")
	assert_true((part("Plugged") as Powered).is_on(), "which ticks its job")
	assert_true((part("CoolingPedal") as PressurePlate).is_on(), "the crate is on the pedal")
	assert_true((part("Breaker") as Lever).is_on(), "the handle is down")
	assert_true((part("CornerEye") as Presence).is_on(), "the temp is by the rack")
	assert_false((part("OfficeEye") as Presence).is_on(), "so the office is off")
	assert_eq((part("OfficeEye") as Presence).line(), "Nobody in the office. Lights off!")
	assert_false((part("Cable") as Cable).is_on(), "and its reel is dead")
	assert_false((part("RackSocket") as PlugSocket).is_on(), "no power at the rack's socket")
	assert_eq(rack.inputs_on(), Vector2i(3, 4), "three lights of four")
	assert_false(rack.is_on(), "the rack does not run")
	assert_signal_emitted(rack, "sputtered", "it coughs")


func test_gary_at_the_office_desk_runs_the_rack_until_the_temp_walks_out() -> void:
	var rack: Machine = part("Rack")
	assert_true(await play(_as_far_as(3.4)), "the run was played to its end")
	assert_true((part("OfficeMat") as PressurePlate).is_on(), "Gary is on the office mat")
	assert_eq((part("OfficeEye") as Presence).line(), "Evening, Gary! Working late?")
	assert_true(rack.is_on(), "with the temp by the rack, it runs")
	assert_true((part("ExitDoor") as Door).is_on(), "and the way out is open")
	var all: Array[Array] = _solution()
	var here: int = _as_far_as(3.4).size()
	assert_true(await play(all.slice(here, _as_far_as(1.6).size())))
	assert_false((part("CornerEye") as Presence).is_on(), "the temp has left the server corner")
	assert_false(rack.is_on(), "the rack has stopped")
	assert_false((part("ExitDoor") as Door).is_on(), "and the way out has shut")
	assert_false((part("Tracker") as MissionTracker).is_complete())


func test_the_crate_and_gary_can_change_places() -> void:
	assert_true(await play(_as_far_as(2.0)), "the run was played to its end")
	(part("Crate") as Crate).send(part("CornerMat").position)
	await wait_physics_frames(3)
	(part("Gary") as Crate).send(part("CoolingPedal").position)
	var back: Array[Array] = [
		["goto", Vector2(-2.0, -2.0)],
		["goto", Vector2(-2.0, 0.2)],
		["goto", Vector2(-0.9, 1.5)],
		["goto", Vector2(3.0, 2.6)],
		["wait", 3.2],
	]
	assert_true(await play(back, 30.0))
	assert_eq((part("CornerEye") as Presence).who(), Presence.Who.MAT, "a crate will do for Gary")
	assert_true((part("Rack") as Machine).is_on(), "the rack runs")
	assert_true((part("ExitDoor") as Door).is_on(), "and the way out is open")


func test_each_heavy_thing_has_a_button_that_calls_it_back() -> void:
	var crate: Crate = part("Crate")
	var gary: Crate = part("Gary")
	var places: Array[Vector3] = [crate.position, gary.position]
	crate.send(Vector3(-6.0, 0.0, -2.0))
	gary.send(Vector3(6.0, 0.0, 3.0))
	(part("CrateButton") as PushButton).pressed.emit()
	(part("GaryButton") as PushButton).pressed.emit()
	await wait_physics_frames(5)
	assert_almost_eq(crate.position, places[0], Vector3.ONE * 0.05)
	assert_almost_eq(gary.position, places[1], Vector3.ONE * 0.05)


func test_a_crate_called_onto_the_other_ones_place_sends_it_home() -> void:
	var crate: Crate = part("Crate")
	var gary: Crate = part("Gary")
	var home: Vector3 = crate.position
	var garys: Vector3 = gary.position
	gary.send(Vector3(3.0, 0.0, -2.0))
	await wait_physics_frames(3)
	crate.send(garys + Vector3(0.3, 0.0, 0.2))
	await wait_physics_frames(5)
	(part("GaryButton") as PushButton).pressed.emit()
	await wait_physics_frames(20)
	assert_almost_eq(crate.position, home, Vector3.ONE * 0.05, "the crate made room")
	assert_almost_eq(gary.position, garys, Vector3.ONE * 0.05, "and Gary is back by the coat stand")
	crate.send(Vector3(0.0, -20.0, 0.0))
	await wait_physics_frames(5)
	assert_almost_eq(crate.position, home, Vector3.ONE * 0.05, "nothing that falls is lost")


func _solution() -> Array[Array]:
	var steps: Array[Array] = []
	steps.assign(_level.get("SOLUTION"))
	return steps


## The solution as far as its first wait of so many seconds, with that wait.
func _as_far_as(wait: float) -> Array[Array]:
	var all: Array[Array] = _solution()
	for index: int in all.size():
		if all[index][0] == "wait" and is_equal_approx(all[index][1], wait):
			return all.slice(0, index + 1)
	return all
