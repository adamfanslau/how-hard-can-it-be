extends "res://tests/shift_test.gd"
## Plays the parcel room (N2-A, docs/puzzles/clever-clogs-2.md) from start to
## finish with scripted input, and checks its dead ends and its ways back.

const LEVEL: PackedScene = preload("res://levels/parcel.tscn")
const WALL_X: float = -1.0


func before_each() -> void:
	await load_level(LEVEL)


func test_room_starts_locked_and_unsolved() -> void:
	assert_false((part("Tracker") as MissionTracker).is_complete())
	assert_false((part("Rig") as Machine).is_on(), "the rig is off")
	assert_eq((part("Rig") as Machine).inputs_on(), Vector2i(0, 3), "three inputs, none on")
	assert_false((part("InnerDoor") as Door).is_on(), "the door between the rooms is shut")
	assert_false((part("ExitDoor") as Door).is_on(), "the way out is shut")
	assert_false((part("Belt") as Conveyor).is_on(), "the belt stands still")
	assert_true((part("Cable") as Cable).is_on(), "the reel is on the mains")


func test_solution_completes_the_shift() -> void:
	assert_true(await play_solution(), "the scripted run reached its last step")
	var cable: Cable = part("Cable")
	assert_true((part("RigSocket") as PlugSocket).is_on(), "the plug is in")
	assert_lt(cable.used(cable.plug.global_position), cable.length, "with cable to spare")
	assert_true((part("FuseBox") as Socket).is_on(), "the fuse is in")
	assert_true((part("LoadPlate") as PressurePlate).is_on(), "the parcel is on the plate")
	assert_true((part("Rig") as Machine).is_on(), "the rig is running")
	assert_true((part("ExitDoor") as Door).is_on(), "the way out is open")
	assert_true((part("Tracker") as MissionTracker).is_complete(), "the shift is complete")


func test_the_temp_on_the_scale_cannot_run_for_the_door() -> void:
	assert_true(await play(_steps("RUN_FOR_IT"), 20.0), "the run was played to its end")
	assert_false((part("InnerDoor") as Door).is_on(), "the door shut behind the scale")
	assert_lt(_hero.position.x, WALL_X, "and the temp is still in goods-in")


func test_the_scale_opens_the_door_for_whatever_is_on_it() -> void:
	var door: Door = part("InnerDoor")
	assert_true(await play(_steps("RUN_FOR_IT").slice(0, 2)))
	await wait_physics_frames(10)
	assert_true(door.is_on(), "open while the temp stands on the scale")
	var all: Array[Array] = _solution()
	assert_true(await play(all.slice(0, 3)))
	await wait_physics_frames(10)
	assert_true(door.is_on(), "and while the parcel does")
	assert_true((part("Belt") as Conveyor).carries(part("Parcel").position), "on the belt's end")


func test_the_plug_does_not_reach_round_by_the_door() -> void:
	# The run cannot get to its end: the cable stops the temp on the way.
	assert_false(await play(_steps("PLUG_BY_THE_DOOR"), 20.0), "the temp never got to the door")
	assert_true(_hero.carrying is Plug, "the temp still has the plug")
	assert_lt(_hero.position.x, WALL_X - 0.8, "held back well short of the door")
	assert_true((part("Cable") as Cable).is_taut(), "by a cable pulled tight")


func test_the_belt_brings_the_plug_and_the_parcel_through_the_hatch() -> void:
	assert_true(await play(_until_the_belt_has_run()), "the run was played to its end")
	var cable: Cable = part("Cable")
	var plug: Plug = cable.plug
	var parcel: Crate = part("Parcel")
	assert_true(plug.loose, "the plug lies on the belt")
	assert_gt(plug.global_position.x, 1.0, "at its far end, in the cold room")
	assert_lt(cable.used(plug.global_position), cable.length, "with cable to spare")
	assert_gt(cable.bends(), 0, "its cable comes through the hatch, round the wall")
	assert_gt(parcel.position.x, WALL_X + 1.0, "the parcel came after it")
	assert_lt(
		parcel.position.x + parcel.size.x / 2.0,
		plug.global_position.x - 0.1,
		"and stopped behind the plug, not on it"
	)
	assert_true((part("Arrived") as Powered).is_on(), "which ticks the first job")
	assert_false((part("InnerDoor") as Door).is_on(), "the door shut as the parcel left the scale")
	assert_gt(_hero.position.x, WALL_X, "with the temp already in the cold room")


func test_the_belt_turned_round_opens_the_door_again() -> void:
	assert_true(await play(_until_the_belt_has_run()))
	var back: Array[Array] = [
		["goto", Vector2(0.3, -2.75), true],
		["use"],
		["wait", 5.0],
	]
	assert_true(await play(back, 20.0))
	assert_almost_eq(part("Parcel").position.x, -2.71, 0.05, "the parcel is back at the near end")
	assert_true((part("Scale") as PressurePlate).is_on(), "on the scale")
	assert_true((part("InnerDoor") as Door).is_on(), "and the door is open")
	assert_false((part("Arrived") as Powered).is_on(), "the first job is unticked")


func test_each_room_has_a_button_that_calls_the_parcel() -> void:
	var parcel: Crate = part("Parcel")
	var start: Vector3 = parcel.position
	(part("ColdButton") as PushButton).pressed.emit()
	await wait_physics_frames(5)
	assert_almost_eq(parcel.position.x, 1.2, 0.05, "the cold room's calls it to the belt's end")
	assert_true((part("Belt") as Conveyor).carries(parcel.position), "where the belt has it")
	(part("GoodsButton") as PushButton).pressed.emit()
	await wait_physics_frames(5)
	assert_almost_eq(parcel.position.x, start.x, 0.05, "the one in goods-in calls it to its start")
	assert_false((part("Scale") as PressurePlate).is_on(), "which is off the scale")


func test_the_fuse_is_out_of_reach_from_the_floor() -> void:
	var fuse: Carryable = part("Fuse")
	# Beside the cabinet in the cold room, at its open sides, with a jump.
	for place: Vector3 in [Vector3(4.95, 0.0, -2.3), Vector3(6.2, 0.0, -1.45)]:
		_hero.position = place
		await wait_physics_frames(3)
		var hop: Array[Array] = [["jump", 0.12], ["wait", 0.12], ["use"], ["wait", 0.6]]
		assert_true(await play(hop, 10.0))
		assert_null(_hero.carrying, "nothing was picked up from %s" % place)
	assert_true(fuse.loose, "the fuse is still on the cabinet")
	assert_almost_eq(fuse.position.y, 1.2, 0.01)


func _steps(constant: String) -> Array[Array]:
	var steps: Array[Array] = []
	steps.assign(_level.get(constant))
	return steps


func _solution() -> Array[Array]:
	return _steps("SOLUTION")


## The solution as far as the belt's first run: the plug and the parcel have
## come through, and the belt still runs.
func _until_the_belt_has_run() -> Array[Array]:
	var all: Array[Array] = _solution()
	for index: int in all.size():
		if all[index][0] == "wait" and all[index][1] == 4.0:
			return all.slice(0, index + 1)
	return all
