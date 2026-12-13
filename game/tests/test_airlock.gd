extends "res://tests/shift_test.gd"
## The second puzzle room: plays the solution in docs/puzzles/airlock.md, and
## checks the interlock, the shortcut that must not work and the ways back.

const LEVEL: PackedScene = preload("res://levels/airlock.tscn")


func before_each() -> void:
	await load_level(LEVEL)


func test_room_starts_with_both_doors_shut() -> void:
	assert_false((part("InnerDoor") as Door).is_on(), "the inner door is shut")
	assert_false((part("ExitDoor") as Door).is_on(), "the outer door is shut")
	assert_false((part("Tracker") as MissionTracker).is_complete())


func test_solution_completes_the_shift() -> void:
	assert_true(await play_solution(), "the scripted run reached its last step")
	assert_false((part("InnerDoor") as Door).is_on(), "the inner door is shut")
	assert_true((part("OuterPedal") as PressurePlate).is_on(), "the crate holds the pedal")
	assert_true((part("ExitDoor") as Door).is_on(), "the outer door is open")
	assert_true((part("Tracker") as MissionTracker).is_complete(), "the shift is complete")


func test_outer_door_stays_shut_while_inner_door_is_open() -> void:
	var handle: Lever = part("InnerHandle")
	var outer: Door = part("ExitDoor")
	(part("Crate") as Crate).global_position = (part("OuterPedal") as Node3D).global_position
	handle.set_on(true)
	await wait_physics_frames(5)
	assert_true((part("InnerDoor") as Door).is_on(), "the handle opens the inner door")
	assert_true((part("OuterPedal") as PressurePlate).is_on(), "the pedal is held down")
	assert_false(outer.is_on(), "but the outer door stays shut: the inner one is open")
	handle.set_on(false)
	await wait_physics_frames(5)
	assert_true(outer.is_on(), "shutting the inner door lets the outer one open")


func test_standing_on_the_pedal_and_running_for_it_does_not_work() -> void:
	_hero.global_position = (part("OuterPedal") as Node3D).global_position
	await wait_physics_frames(5)
	assert_true((part("ExitDoor") as Door).is_on(), "the hero's weight opens the outer door")
	var dash: Array[Array] = [["goto", Vector2(4.2, -1.5)], ["goto", Vector2(6.5, -1.5)]]
	await play(dash, 6.0)
	assert_false((part("ExitDoor") as Door).is_on(), "it shut when the hero stepped off")
	assert_lt(_hero.position.x, 5.0, "the hero is still inside")
	assert_false((part("Exit") as ExitZone).is_on())


func test_inner_door_does_not_shut_on_the_crate() -> void:
	var handle: Lever = part("InnerHandle")
	var inner: Door = part("InnerDoor")
	handle.set_on(true)
	await wait_physics_frames(5)
	(part("Crate") as Crate).global_position = inner.global_position
	await wait_physics_frames(5)
	handle.set_on(false)
	await wait_physics_frames(10)
	assert_true(inner.is_on(), "the door waits while the crate is in the doorway")
	assert_false((part("ExitDoor") as Door).is_powered(), "so the outer door gets no signal")
	(part("CrateButton") as PushButton).pressed.emit()
	await wait_physics_frames(10)
	assert_false(inner.is_on(), "with the crate gone it shuts")


func test_hero_can_climb_back_out_of_the_airlock() -> void:
	_hero.global_position = Vector3(3.0, 0.0, 0.0)
	await wait_physics_frames(5)
	var back: Array[Array] = [
		["goto", Vector2(2.0, -2.2)], ["goto", Vector2(0.5, -2.2)], ["goto", Vector2(-1.5, -2.2)]
	]
	assert_true(await play(back, 12.0))
	assert_lt(_hero.position.x, 0.0, "the hero is back in the lab")
	assert_almost_eq(_hero.position.y, 0.0, 0.05, "and on the floor")
