extends "res://tests/shift_test.gd"
## The four parts of Gate P: the conveyor, the valve and its pipes, the cable
## with its plug and socket, and the gears on their board. Each alone on a
## bare floor, and then all four in the room made for trying them.

const HERO_SCENE: PackedScene = preload("res://actors/hero.tscn")
const ROOM: PackedScene = preload("res://levels/parts_room.tscn")
const PARTS: String = "res://mechanics/%s.tscn"

var _input: Dictionary
var _room: Node3D


func before_each() -> void:
	_input = {"move": Vector2.ZERO, "jump": false, "walk": false, "interact": false}
	_room = Node3D.new()
	add_child_autofree(_room)
	_room.add_child(Kit.blocker(Vector3(40.0, 0.2, 40.0), Vector3(0.0, -0.1, 0.0)))


# ------------------------------------------------------------------ conveyor


func test_a_belt_carries_a_crate_only_while_it_has_power() -> void:
	var power: Port = _switch("Power")
	var belt: Conveyor = _part("conveyor", "Belt", Vector3.ZERO)
	belt.add_input(power)
	var crate: Crate = _part("crate", "Crate", Vector3(-1.0, 0.0, 0.0))
	await wait_physics_frames(30)
	assert_almost_eq(crate.position.x, -1.0, 0.01, "a belt without power moves nothing")
	_turn_on(belt, power, true)
	await wait_physics_frames(60)
	assert_almost_eq(crate.position.x, -1.0 + Conveyor.SPEED, 0.1, "a second of belt is its speed")
	_turn_on(belt, power, false)
	var stopped_at: float = crate.position.x
	await wait_physics_frames(30)
	assert_almost_eq(crate.position.x, stopped_at, 0.01, "and it stops with the belt")


func test_a_belt_sets_a_crate_down_past_its_end_and_fetches_it_back() -> void:
	var power: Port = _switch("Power")
	var turn: Port = _switch("Turn")
	var belt: Conveyor = _part("conveyor", "Belt", Vector3.ZERO)
	belt.add_input(power)
	belt.reverse.add_input(turn)
	var crate: Crate = _part("crate", "Crate", Vector3(0.0, 0.0, 0.0))
	await wait_physics_frames(5)
	_turn_on(belt, power, true)
	await wait_physics_frames(200)
	var end: float = belt.length / 2.0
	assert_between(crate.position.x, end, end + 0.4, "the crate is left just past the end")
	await wait_physics_frames(30)
	assert_true(belt.carries(crate.position), "where the belt can still take hold of it")
	_turn_on(belt.reverse, turn, true)
	assert_almost_eq(belt.heading().x, -1.0, 0.001, "power at Reverse turns the belt round")
	await wait_physics_frames(90)
	assert_lt(crate.position.x, 0.5, "and the crate comes back: nothing is lost down a belt")


func test_a_belt_carries_the_temp_and_a_thing_put_down_on_it() -> void:
	var power: Port = _switch("Power")
	var belt: Conveyor = _part("conveyor", "Belt", Vector3.ZERO)
	belt.add_input(power)
	var fuse: Carryable = _part("carryable", "Fuse", Vector3(-1.0, 0.02, 0.3))
	var temp: Hero = await _temp_at(Vector3(-1.0, 0.0, -0.2))
	_turn_on(belt, power, true)
	await wait_physics_frames(60)
	assert_gt(temp.position.x, -0.2, "the temp rides along, standing still")
	assert_gt(fuse.position.x, -0.2, "and so does the fuse")
	_input.move = Vector2(-1.0, 0.0)
	await wait_physics_frames(60)
	assert_lt(temp.position.x, -0.2, "running beats the belt")


# ------------------------------------------------------------------ valve and pipes


func test_a_valve_on_the_mains_is_on_while_it_is_open() -> void:
	var valve: Valve = _part("valve", "Valve", Vector3.ZERO)
	await wait_physics_frames(3)
	assert_false(valve.is_on(), "shut")
	valve.set_open(true)
	assert_true(valve.is_on(), "open")
	assert_false(valve.branch.is_on(), "a plain valve sends nothing out of its side")


func test_a_valve_lets_through_only_what_it_is_fed() -> void:
	var supply: Port = _switch("Supply")
	var valve: Valve = _part("valve", "Valve", Vector3.ZERO, {&"open": true})
	valve.add_input(supply)
	await wait_physics_frames(3)
	assert_false(valve.is_on(), "open, but dry")
	_turn_on(valve, supply, true)
	assert_true(valve.is_on(), "open and fed")
	valve.set_open(false)
	assert_false(valve.is_on(), "fed, but shut")


func test_a_diverter_sends_the_flow_out_of_its_side_until_it_is_turned() -> void:
	var valve: Valve = _part("valve", "Valve", Vector3.ZERO, {&"diverter": true})
	await wait_physics_frames(3)
	assert_true(valve.branch.is_on(), "to the side to begin with")
	assert_false(valve.is_on())
	var temp: Hero = await _temp_at(Vector3(0.0, 0.0, 0.9))
	assert_eq(temp.focus, valve.wheel, "the wheel is what the temp would use")
	assert_eq(valve.wheel.prompt_for(temp), "Turn the valve")
	await _press_use()
	assert_true(valve.is_turning(), "the wheel takes a moment")
	assert_false(valve.wheel.can_interact(temp), "and cannot be turned again meanwhile")
	await wait_seconds(1.0)
	assert_true(valve.is_on(), "straight on, once turned")
	assert_false(valve.branch.is_on())


func test_a_pipe_brings_what_a_valve_lets_through() -> void:
	var valve: Valve = _part("valve", "Valve", Vector3.ZERO)
	var tank: Powered = Powered.new()
	tank.name = "Tank"
	tank.position = Vector3(3.0, 0.0, 0.0)
	_room.add_child(tank)
	var pipe: Pipe = _part(
		"pipe",
		"Pipe",
		Vector3.ZERO,
		{
			&"source": NodePath("../Valve"),
			&"target": NodePath("../Tank"),
			&"from_offset": Valve.OUT,
			&"to_offset": Vector3(0.0, 0.5, 0.0),
		}
	)
	await wait_physics_frames(3)
	assert_gt(pipe.get_child_count(), 4, "the pipe is drawn: down, along, up, and its joints")
	assert_false(tank.is_on(), "nothing comes through a shut valve")
	valve.set_open(true)
	assert_true(tank.is_on(), "open, it arrives")


# ------------------------------------------------------------------ plug and cable


func test_a_cable_holds_the_temp_back_when_it_runs_out() -> void:
	var cable: Cable = _part("cable", "Cable", Vector3.ZERO, {&"length": 3.0})
	var temp: Hero = await _temp_at(Vector3(0.0, 0.0, 1.2))
	temp.pick_up(cable.plug)
	_input.move = Vector2(0.0, 1.0)
	await wait_physics_frames(240)
	var reach: float = cable.spout().z + cable.length
	assert_almost_eq(temp.position.z, reach, 0.12, "as far as the cable goes, and no further")
	assert_true(cable.is_taut(), "the cable is pulled tight")
	_input.move = Vector2(1.0, 0.0)
	await wait_physics_frames(90)
	assert_lt(cable.used(temp.position), cable.length + 0.1, "nor round in a wider circle")
	_input.move = Vector2(0.0, -1.0)
	await wait_physics_frames(40)
	assert_false(cable.is_taut(), "walking back slackens it")


func test_a_cable_bends_round_what_is_in_the_way_and_straightens_again() -> void:
	_room.add_child(Greybox.solid(Vector3(1.0, 1.0, 1.0), Color.WHITE, Vector3(0.0, 0.5, 2.0)))
	var cable: Cable = _part("cable", "Cable", Vector3.ZERO, {&"length": 9.0})
	_hero = await _temp_at(Vector3(0.0, 0.0, 1.0))
	_hero.pick_up(cable.plug)
	assert_true(
		await play([["goto", Vector2(1.5, 1.0), false], ["goto", Vector2(1.5, 3.2), false]])
	)
	assert_eq(cable.bends(), 0, "nothing is in the way yet")
	assert_true(await play([["goto", Vector2(0.0, 3.6), false]]))
	assert_gt(cable.bends(), 0, "behind the block, the cable goes round its corner")
	var straight: float = Vector2(0.0, 3.6).distance_to(Vector2(0.0, cable.spout().z))
	assert_gt(cable.used(_hero.position), straight + 0.5, "which takes more of it")
	assert_true(
		await play([["goto", Vector2(1.5, 3.2), false], ["goto", Vector2(1.5, 1.0), false]])
	)
	assert_eq(cable.bends(), 0, "and coming back the same way lets the bend go")


func test_a_cable_does_not_jump_to_the_other_side_of_a_block() -> void:
	_room.add_child(Greybox.solid(Vector3(1.0, 1.0, 1.0), Color.WHITE, Vector3(0.0, 0.5, 2.0)))
	var cable: Cable = _part("cable", "Cable", Vector3.ZERO, {&"length": 20.0})
	_hero = await _temp_at(Vector3(0.0, 0.0, 1.0))
	_hero.pick_up(cable.plug)
	var round: Array[Array] = [
		["goto", Vector2(1.5, 1.0), false],
		["goto", Vector2(1.5, 3.4), false],
		["goto", Vector2(-1.5, 3.4), false],
		["goto", Vector2(-1.5, 1.0), false],
	]
	assert_true(await play(round))
	# From here the reel is in plain sight, but the cable went round the far side.
	assert_gt(cable.bends(), 1, "the cable still lies round the block")
	assert_gt(cable.used(_hero.position), 5.0, "the long way")


func test_a_socket_is_on_while_a_live_cable_is_plugged_into_it() -> void:
	var power: Port = _switch("Power")
	var cable: Cable = _part(
		"cable", "Cable", Vector3.ZERO, {&"length": 4.0, &"live_from": NodePath("../Power")}
	)
	var socket: PlugSocket = _part("plug_socket", "Outlet", Vector3(2.0, 0.0, 0.0))
	watch_signals(socket)
	var temp: Hero = await _temp_at(Vector3(2.0, 0.0, 1.0))
	assert_false(socket.can_interact(temp), "empty hands have nothing to plug in")
	temp.pick_up(cable.plug)
	await wait_physics_frames(3)
	assert_eq(socket.prompt_for(temp), "Put the plug in")
	socket.interact(temp)
	await wait_physics_frames(3)
	assert_null(temp.carrying, "the plug is in")
	assert_false(socket.is_on(), "but the cable is dead")
	power.set_on(true)
	assert_true(socket.is_on(), "live cable, live socket")
	assert_signal_emitted(socket, "state_changed")
	socket.interact(temp)
	assert_eq(temp.carrying, cable.plug, "the plug comes out again")
	assert_false(socket.is_on())


func test_a_plug_does_not_go_in_where_its_cable_cannot_reach() -> void:
	var cable: Cable = _part("cable", "Cable", Vector3.ZERO, {&"length": 2.0})
	var socket: PlugSocket = _part("plug_socket", "Outlet", Vector3(4.0, 0.0, 0.0))
	var temp: Hero = await _temp_at(Vector3(0.0, 0.0, 1.0))
	temp.pick_up(cable.plug)
	_input.move = Vector2(1.0, 0.0)
	await wait_physics_frames(200)
	assert_lt(temp.position.x, 2.3, "the cable stops the temp short of the socket")
	# Close enough to touch it would be another matter: put the temp there.
	temp.position = Vector3(4.0, 0.0, 0.9)
	assert_eq(socket.prompt_for(temp), "The cable will not reach")
	socket.interact(temp)
	assert_eq(temp.carrying, cable.plug, "the plug stays in the hand")
	assert_false(socket.is_on())


# ------------------------------------------------------------------ gears


func test_gears_in_a_row_turn_turn_about_and_the_last_one_the_right_way() -> void:
	var board: GearBoard = await _board(
		Vector2(-0.9, 0.95),
		Vector2(0.9, 0.95),
		[Vector2(-0.5, 0.95), Vector2(0.0, 0.95), Vector2(0.5, 0.95)]
	)
	assert_false(board.is_on(), "bare pegs: the last gear stands")
	var gears: Array[Gear] = [
		_gear(Gear.Size.SMALL), _gear(Gear.Size.LARGE), _gear(Gear.Size.SMALL)
	]
	for index: int in gears.size():
		assert_true(board.fits(board.peg(index), gears[index]))
		board.peg(index).hang(gears[index])
		board.rework()
		assert_eq(board.is_on(), index == 2, "it takes all three to reach the last gear")
	await wait_physics_frames(3)
	var before: Array[float] = []
	for gear: Gear in gears:
		before.append(gear.wheel.rotation.y)
	await wait_physics_frames(10)
	var turned: Array[float] = []
	for index: int in gears.size():
		turned.append(angle_difference(before[index], gears[index].wheel.rotation.y))
	assert_gt(turned[0], 0.0, "the first one turns against the motor")
	assert_lt(turned[1], 0.0, "the next the other way")
	assert_gt(turned[2], 0.0, "and so on")
	assert_almost_eq(
		turned[0] / -turned[1], 28.0 / 12.0, 0.05, "a small gear turns faster than a large one"
	)


func test_an_even_row_turns_the_last_gear_backwards() -> void:
	var board: GearBoard = await _board(
		Vector2(-0.6, 0.95), Vector2(0.5, 0.95), [Vector2(-0.2, 0.95), Vector2(0.1, 0.95)]
	)
	watch_signals(board)
	board.peg(0).hang(_gear(Gear.Size.SMALL))
	board.peg(1).hang(_gear(Gear.Size.SMALL))
	board.rework()
	assert_true(board.is_turning(), "the gears turn")
	assert_true(board.is_backwards(), "but the last one against its arrow")
	assert_false(board.is_on(), "which does not count")
	assert_signal_emitted(board, "backwards")


func test_three_gears_that_all_touch_jam() -> void:
	var board: GearBoard = await _board(
		Vector2(-0.25, 0.8), Vector2(1.3, 0.95), [Vector2(0.25, 0.8), Vector2(0.0, 1.233)]
	)
	board.peg(0).hang(_gear(Gear.Size.MEDIUM))
	board.rework()
	assert_true(board.is_turning(), "two turn")
	board.peg(1).hang(_gear(Gear.Size.MEDIUM))
	board.rework()
	assert_true(board.is_jammed(), "three in a ring cannot")
	assert_false(board.is_turning())


func test_a_gear_too_big_for_its_peg_stays_in_the_hand() -> void:
	var board: GearBoard = await _board(
		Vector2(-0.9, 0.95), Vector2(0.9, 0.95), [Vector2(-0.5, 0.95)]
	)
	var large: Gear = _gear(Gear.Size.LARGE)
	var temp: Hero = await _temp_at(Vector3(-0.5, 0.0, 1.2))
	temp.pick_up(large)
	await wait_physics_frames(3)
	assert_eq(temp.focus, board.peg(0), "the peg is what the temp would use")
	assert_eq(board.peg(0).prompt_for(temp), "The gear will not fit here")
	await _press_use()
	assert_eq(temp.carrying, large, "it does not go on")
	assert_null(board.peg(0).gear)
	temp.put_down()
	large.position = Vector3(0.0, 0.0, 5.0)
	var small: Gear = _gear(Gear.Size.SMALL)
	temp.pick_up(small)
	await wait_physics_frames(3)
	assert_eq(board.peg(0).prompt_for(temp), "Hang the gear")
	await _press_use()
	assert_eq(board.peg(0).gear, small, "a small one does")
	await _press_use()
	assert_eq(temp.carrying, small, "and comes off again")


# ------------------------------------------------------------------ the room


func test_the_room_for_trying_them_can_be_finished_by_its_script() -> void:
	await load_level(ROOM)
	var steps: Array[Array] = []
	steps.assign(_level.get("DEMO"))
	assert_true(await play(steps, 150.0), "the scripted run gets to its end")
	assert_true(part("Pedal").call(&"is_on"), "the belt took the crate to the pedal")
	assert_true(part("Diverter").call(&"is_on"), "the valves send the flow to the rack")
	assert_true(part("Outlet").call(&"is_on"), "the plug is in")
	assert_true(part("Board").call(&"is_on"), "the last gear turns the right way")
	assert_true(part("Rack").call(&"is_on"), "and the rack runs")
	# The crate is behind glass now. The other handle fetches it back.
	(part("TurnLever") as Lever).set_on(true)
	await wait_seconds(2.5)
	assert_lt((part("Crate") as Crate).position.x, -6.5, "the belt brings the crate out again")


# ------------------------------------------------------------------ helpers


func _part(scene: String, part_name: String, at: Vector3, values: Dictionary = {}) -> Node3D:
	var result: Node3D = (load(PARTS % scene) as PackedScene).instantiate()
	result.name = part_name
	result.position = at
	for key: StringName in values:
		result.set(key, values[key])
	_room.add_child(result)
	return result


## Something that can be switched on and off, to power a part with.
func _switch(switch_name: String) -> Port:
	var result: Port = Port.new()
	result.name = switch_name
	_room.add_child(result)
	return result


func _turn_on(target: Powered, source: Port, on: bool) -> void:
	source.set_on(on)
	target.set_input(source, on)


func _temp_at(place: Vector3) -> Hero:
	var temp: Hero = HERO_SCENE.instantiate()
	temp.autopilot = func() -> Dictionary: return _input
	temp.position = place
	temp.rotation.y = PI
	_room.add_child(temp)
	await wait_physics_frames(6)
	return temp


func _press_use() -> void:
	_input.interact = true
	await wait_physics_frames(2)
	_input.interact = false
	await wait_physics_frames(4)


func _gear(size: Gear.Size) -> Gear:
	return _part("gear", "Gear", Vector3(0.0, 0.0, 3.0), {&"size": size}) as Gear


func _board(drive: Vector2, goal: Vector2, pegs: Array[Vector2]) -> GearBoard:
	var board: GearBoard = _part(
		"gear_board",
		"Board",
		Vector3.ZERO,
		{&"drive_at": drive, &"goal_at": goal, &"pegs": PackedVector2Array(pegs)}
	)
	await wait_physics_frames(3)
	return board
