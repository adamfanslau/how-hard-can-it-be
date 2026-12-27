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
	assert_true((part("GearBoard") as GearBoard).is_on(), "its wheel turns the right way")
	assert_almost_eq((part("Dish") as Machine).tipped(), -38.0, 1.0, "so it points at the sky")
	assert_true((part("Tracker") as MissionTracker).is_complete(), "the shift is complete")
	assert_ne((part("Hud") as Hud).second_note_text(), "", "the second note came")


## Starts the dish without the walk: the motor of the gear board runs.
func _run_the_dish() -> void:
	var dish: Machine = part("Dish")
	for wire: String in ["WireDishFuse", "WireStart", "WireBrake"]:
		dish.set_input(part(wire), true)
	await wait_physics_frames(3)


## Hangs the level's three gears as `on` says: for each of GearA, GearB and
## GearBig the peg it goes on, or -1 to leave it off. Returns false if one of
## them would not go on.
func _hang(on: Array[int]) -> bool:
	var board: GearBoard = part("GearBoard")
	var names: Array[String] = ["GearA", "GearB", "GearBig"]
	for index: int in names.size():
		if on[index] < 0:
			continue
		var peg: GearPeg = board.peg(on[index])
		var gear: Gear = part(names[index])
		if peg.gear != null or not board.fits(peg, gear):
			return false
		peg.hang(gear)
	board.rework()
	return true


func test_the_door_wants_the_dish_to_point_up() -> void:
	var door: Door = part("ExitDoor")
	var board: GearBoard = part("GearBoard")
	var hud: Hud = part("Hud")
	assert_false(hud.is_listed(3), "pointing it is not on the list yet")
	assert_true(_hang([-1, -1, 2]), "the gears can be hung before the dish runs")
	assert_false(board.is_turning(), "they turn only once it does")
	await _run_the_dish()
	assert_true((part("Tracker") as MissionTracker).is_second(), "the dish runs: the second note")
	assert_true(board.is_on(), "the big gear by itself turns the dish's wheel the right way")
	await wait_physics_frames(5)
	assert_true(door.is_on(), "and the door opens")
	board.peg(2).interact(_hero)
	await wait_physics_frames(5)
	assert_true(_hero.carrying is Gear, "a gear comes off as it went on")
	assert_false(door.is_on(), "and the door shuts again")


func test_two_gears_turn_the_dish_backwards_and_three_jam() -> void:
	var board: GearBoard = part("GearBoard")
	var dish: Machine = part("Dish")
	await _run_the_dish()
	assert_true(_hang([0, 1, -1]), "the two from the floor fit the two high pegs")
	assert_true(board.is_backwards(), "and turn the dish's wheel backwards")
	assert_false(board.is_on())
	await wait_seconds(Machine.TIP_SECONDS + 0.3)
	assert_almost_eq(dish.tipped(), 80.0, 1.0, "the dish nods down at the car park")
	assert_true(_hang([-1, -1, 2]), "the big one still goes on")
	assert_true(board.is_jammed(), "and now nothing can turn")
	assert_false((part("ExitDoor") as Door).is_on(), "the door stays shut")
	for index: int in 2:
		board.peg(index).interact(_hero)
		_hero.take_carried()
	await wait_seconds(Machine.TIP_SECONDS + 0.3)
	assert_true(board.is_on(), "with the two taken off, the big one is right")
	assert_almost_eq(dish.tipped(), -38.0, 1.0, "and the dish tips up")


func test_every_way_of_hanging_the_three_gears() -> void:
	var board: GearBoard = part("GearBoard")
	await _run_the_dish()
	var tried: int = 0
	for a: int in range(-1, 3):
		for b: int in range(-1, 3):
			for big: int in range(-1, 3):
				var on: Array[int] = [a, b, big]
				var what: String = "A, B and the big one on %s" % [on]
				# Take everything off first.
				for index: int in 3:
					var peg: GearPeg = board.peg(index)
					if peg.gear:
						peg.gear.reparent(_level)
						peg.gear = null
				board.rework()
				if (a >= 0 and a == b) or (a >= 0 and a == big) or (b >= 0 and b == big):
					continue
				var fitted: bool = _hang(on)
				if big == 0 or big == 1:
					assert_false(fitted, "the big gear does not go on a high peg: " + what)
					continue
				assert_true(fitted, "these all go on: " + what)
				tried += 1
				var both: bool = (a == 0 and b == 1) or (a == 1 and b == 0)
				assert_eq(board.is_on(), big == 2 and not both, "right: " + what)
				assert_eq(board.is_jammed(), big == 2 and both, "jammed: " + what)
				assert_eq(board.is_backwards(), big != 2 and both, "backwards: " + what)
	assert_gt(tried, 15, "that was every way")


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
