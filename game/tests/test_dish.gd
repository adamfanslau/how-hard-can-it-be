extends "res://tests/shift_test.gd"
## The third puzzle room: plays the solution in docs/puzzles/dish.md, and
## checks the goods lift and the way back from the obvious wrong start.

const LEVEL: PackedScene = preload("res://levels/dish.tscn")


func before_each() -> void:
	await load_level(LEVEL)


func test_room_starts_with_the_fuse_in_the_lift() -> void:
	assert_true((part("LiftFuseBox") as Socket).is_on(), "the fuse starts in the lift's box")
	assert_false((part("Lift") as Lift).is_on(), "the lift is down: nobody has pulled its handle")
	assert_eq((part("Dish") as Machine).inputs_on(), Vector2i(0, 3), "three inputs, none on")
	assert_false((part("ExitDoor") as Door).is_on(), "the door is shut")


func test_solution_completes_the_shift() -> void:
	assert_true(await play_solution(), "the scripted run reached its last step")
	assert_true((part("DishFuseBox") as Socket).is_on(), "the fuse is in the dish")
	assert_false((part("LiftFuseBox") as Socket).is_on(), "and not in the lift")
	assert_true((part("BrakePedal") as PressurePlate).is_on(), "the crate holds the pedal")
	assert_true((part("Dish") as Machine).is_on(), "the dish is running")
	assert_true((part("Tracker") as MissionTracker).is_complete(), "the shift is complete")


func test_lift_carries_hero_and_crate_and_sinks_without_its_fuse() -> void:
	var lift: Lift = part("Lift")
	var crate: Crate = part("Crate")
	crate.global_position = lift.global_position + Vector3(0.5, 0.0, 0.0)
	_hero.global_position = lift.global_position + Vector3(-0.6, 0.0, 0.0)
	(part("LiftHandle") as Lever).set_on(true)
	await wait_physics_frames(150)
	assert_almost_eq(lift.height(), 1.8, 0.01, "the lift is up")
	assert_almost_eq(_hero.global_position.y, 1.8, 0.05, "the hero rode up")
	assert_almost_eq(crate.global_position.y, 1.8, 0.05, "the crate rode up")
	# Take the fuse out, as the hero would.
	var box: Socket = part("LiftFuseBox")
	box.interact(_hero)
	await wait_physics_frames(150)
	assert_false(lift.is_on(), "no fuse, no lift")
	assert_almost_eq(lift.height(), 0.0, 0.01, "the lift is down")
	assert_almost_eq(_hero.global_position.y, 0.0, 0.05, "the hero came down with it")
	assert_almost_eq(crate.global_position.y, 0.0, 0.05, "and so did the crate")


func test_fuse_taken_to_the_dish_first_can_come_back() -> void:
	var lift_box: Socket = part("LiftFuseBox")
	var dish_box: Socket = part("DishFuseBox")
	lift_box.interact(_hero)
	dish_box.interact(_hero)
	(part("LiftHandle") as Lever).set_on(true)
	await wait_physics_frames(60)
	assert_true(dish_box.is_on(), "the fuse is in the dish")
	assert_almost_eq((part("Lift") as Lift).height(), 0.0, 0.01, "so the lift does not move")
	dish_box.interact(_hero)
	lift_box.interact(_hero)
	await wait_physics_frames(150)
	assert_almost_eq((part("Lift") as Lift).height(), 1.8, 0.01, "fuse back: the lift works again")


func test_crate_button_brings_the_crate_down_from_the_deck() -> void:
	var crate: Crate = part("Crate")
	var start: Vector3 = crate.global_position
	crate.global_position = Vector3(5.0, 1.8, -0.2)
	await wait_physics_frames(3)
	(part("CrateButton") as PushButton).pressed.emit()
	await wait_physics_frames(3)
	assert_almost_eq(crate.global_position, start, Vector3.ONE * 0.02, "the crate is back")
