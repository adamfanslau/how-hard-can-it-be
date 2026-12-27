extends GutTest
## Checks the puzzle parts one at a time, and the ways out of a dead end that
## docs/puzzles/server-room.md promises.

const LEVEL: PackedScene = preload("res://levels/server_room.tscn")

var _level: Node3D
var _hero: Hero


func before_each() -> void:
	_level = LEVEL.instantiate()
	add_child_autofree(_level)
	_hero = _level.get_node("Hero")
	_hero.autopilot = func() -> Dictionary:
		return {"move": Vector2.ZERO, "jump": false, "walk": false}
	await wait_physics_frames(3)


func test_powered_needs_all_inputs_by_default() -> void:
	var lamp: Powered = autofree(Powered.new())
	var first: Node = autofree(Node.new())
	var second: Node = autofree(Node.new())
	lamp.add_input(first)
	lamp.add_input(second)
	lamp.set_input(first, true)
	assert_false(lamp.is_on(), "one of two inputs is not enough")
	lamp.set_input(second, true)
	assert_true(lamp.is_on(), "both inputs switch it on")
	lamp.set_input(first, false)
	assert_false(lamp.is_on(), "losing one switches it off")
	lamp.require_all = false
	lamp.set_input(second, true)
	assert_true(lamp.is_on(), "with require_all off, one input is enough")


func test_fuse_goes_into_the_fuse_box_and_comes_out_again() -> void:
	var fuse: Carryable = _level.get_node("Fuse")
	var box: Socket = _level.get_node("FuseBox")
	var rack: Machine = _level.get_node("Rack")
	assert_false(box.can_interact(_hero), "empty hands cannot fill the fuse box")
	_hero.pick_up(fuse)
	assert_eq(_hero.carrying, fuse)
	box.interact(_hero)
	await wait_physics_frames(2)
	assert_true(box.is_on(), "the fuse box is on")
	assert_null(_hero.carrying, "the hero's hands are empty")
	assert_eq(rack.inputs_on(), Vector2i(1, 3), "the rack sees one input of three")
	box.interact(_hero)
	await wait_physics_frames(2)
	assert_false(box.is_on(), "the fuse box is off again")
	assert_eq(_hero.carrying, fuse, "the hero has the fuse back")


func test_fuse_can_be_put_down_and_picked_up() -> void:
	var fuse: Carryable = _level.get_node("Fuse")
	_hero.pick_up(fuse)
	assert_false(fuse.can_interact(_hero), "a carried fuse cannot be picked up again")
	_hero.put_down()
	assert_null(_hero.carrying)
	assert_almost_eq(fuse.global_position.y, 0.0, 0.02, "the fuse is on the floor")
	assert_true(fuse.can_interact(_hero), "and can be picked up again")


func test_fuse_is_not_put_down_inside_the_rack() -> void:
	var fuse: Carryable = _level.get_node("Fuse")
	var rack: Machine = _level.get_node("Rack")
	_hero.global_position = rack.global_position + Vector3(0.0, 0.0, 0.7)
	_hero.rotation.y = PI  # facing the rack
	await wait_physics_frames(3)
	_hero.pick_up(fuse)
	_hero.put_down()
	assert_null(_hero.carrying)
	assert_gt(fuse.global_position.z, rack.global_position.z + 0.4, "the fuse is in front of it")


func test_inverted_wire_carries_a_signal_while_its_source_is_off() -> void:
	var source: Lever = autofree(Lever.new())
	var target: Powered = Powered.new()
	var wire: Wire = Wire.new()
	source.name = "Source"
	target.name = "Target"
	wire.source = NodePath("../Source")
	wire.target = NodePath("../Target")
	wire.inverted = true
	var holder: Node3D = Node3D.new()
	holder.add_child(source)
	holder.add_child(target)
	holder.add_child(wire)
	add_child_autofree(holder)
	await wait_physics_frames(2)
	assert_true(target.is_on(), "source off: the inverted wire is live")
	source.set_on(true)
	assert_false(target.is_on(), "source on: the inverted wire is dead")


func test_standing_on_the_pedal_holds_it_only_while_there() -> void:
	var pedal: PressurePlate = _level.get_node("CoolingPedal")
	assert_false(pedal.is_on())
	_hero.global_position = pedal.global_position
	await wait_physics_frames(4)
	assert_true(pedal.is_on(), "the hero's weight holds it down")
	_hero.global_position = Vector3(-0.5, 0.0, 2.5)
	await wait_physics_frames(4)
	assert_false(pedal.is_on(), "stepping off lets it up")


func test_crate_button_brings_the_crate_back_from_a_corner() -> void:
	var crate: Crate = _level.get_node("Crate")
	var start: Vector3 = crate.global_position
	crate.global_position = Vector3(4.05, 0.0, -3.05)
	await wait_physics_frames(2)
	(_level.get_node("CrateButton") as PushButton).pressed.emit()
	await wait_physics_frames(2)
	assert_almost_eq(
		crate.global_position, start, Vector3.ONE * 0.02, "the crate is back at its start"
	)


func test_the_doors_cable_is_live_only_while_the_rack_runs() -> void:
	var rack: Machine = _level.get_node("Rack")
	var door: Door = _level.get_node("ExitDoor")
	var cable: Cable = _level.get_node("Cable")
	for wire: String in ["WireFuse", "WireBreaker", "WireCooling"]:
		assert_false(cable.is_on(), "the cable is dead before %s is on" % wire)
		rack.set_input(_level.get_node(wire), true)
	assert_true(rack.is_on(), "three inputs start the rack")
	await wait_physics_frames(2)
	assert_true(cable.is_on(), "a running rack makes the door's cable live")
	assert_false(door.is_on(), "and the door waits to be plugged in")
	rack.set_input(_level.get_node("WireCooling"), false)
	await wait_physics_frames(4)
	assert_false(cable.is_on(), "losing the cooling kills the cable again")
