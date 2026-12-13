extends GutTest
## Checks what the game relies on in the room and part models: that every
## shift has its room, that a model has the pieces its part moves or lights,
## and that the outdoor scene can be stood on.

const ROOMS: Array[String] = ["server_room", "airlock", "dish"]
## The named pieces of each part model (the list at the top of parts.py).
const PIECES: Dictionary = {
	"lever": ["base", "handle", "knob"],
	"button": ["base", "cap"],
	"fuse_box": ["body", "lamp"],
	"pedal": ["frame", "pad", "feet"],
	"door": ["frame", "panel", "lamp"],
	"lift": ["body", "edge"],
	"rack": ["body", "light_0", "light_1", "light_2", "light_3", "spin"],
	"dish": ["body", "light_0", "light_1", "light_2", "light_3", "spin"],
}


func test_every_part_model_has_its_named_pieces() -> void:
	for part: String in PIECES:
		var model: Node3D = autofree(Kit.model(part))
		for piece: String in PIECES[part]:
			assert_not_null(Kit.piece(model, piece), "%s has a piece called %s" % [part, piece])


func test_every_shift_has_a_room_model_with_walls_that_can_hide() -> void:
	for room: String in ROOMS:
		var level: Node3D = (load("res://levels/%s.tscn" % room) as PackedScene).instantiate()
		add_child_autofree(level)
		await wait_physics_frames(2)
		var shell: GreyboxRoom = level.get_node("Room")
		assert_not_null(shell.art, "%s shows a room model" % room)
		for side: String in ["north", "east", "south", "west"]:
			var wall: Node = shell.find_child("shell_%s_wall" % side, true, false)
			assert_not_null(wall, "%s has a %s wall in its model" % [room, side])
		var colliders: Array[Node] = shell.find_children("col_*", "StaticBody3D", true, false)
		assert_gt(colliders.size(), 3, "%s has solid furniture" % room)
		level.free()


func test_a_running_dish_turns() -> void:
	var dish: Machine = Machine.new()
	dish.model = &"dish"
	add_child_autofree(dish)
	var source: Node = autofree(Node.new())
	dish.add_input(source)
	await wait_physics_frames(2)
	var spinner: Node3D = dish.find_child("spin", true, false)
	assert_almost_eq(spinner.rotation.y, 0.0, 0.001, "a dish with no power stands still")
	dish.set_input(source, true)
	await wait_seconds(0.8)
	assert_gt(absf(spinner.rotation.y), 0.05, "a running dish turns")


func test_the_street_can_be_stood_on_and_not_left() -> void:
	var street: Node3D = (load("res://levels/outside.tscn") as PackedScene).instantiate()
	add_child_autofree(street)
	var hero: Hero = street.get_node("Hero")
	var heading: Vector2 = Vector2.ZERO
	hero.autopilot = func() -> Dictionary: return {"move": heading, "jump": false, "walk": false}
	await wait_seconds(0.5)
	assert_almost_eq(hero.global_position.y, 0.0, 0.05, "the hero stands on the pavement")
	# South, towards the road: the kerb is as far as it goes.
	heading = Vector2(0.0, 1.0)
	await wait_seconds(2.5)
	assert_lt(hero.global_position.z, 3.2, "the hero does not walk into the road")
	assert_almost_eq(hero.global_position.y, 0.0, 0.05, "and is still on the ground")


func test_a_machine_coughs_when_its_handle_is_pulled_too_soon() -> void:
	var rack: Machine = Machine.new()
	rack.model = &"rack"
	add_child_autofree(rack)
	var handle: Lever = autofree(Lever.new())
	var pedal: Node = autofree(Node.new())
	rack.add_input(handle)
	rack.add_input(pedal)
	watch_signals(rack)
	rack.set_input(pedal, false)
	rack.set_input(handle, true)
	assert_signal_emit_count(rack, "sputtered", 1, "the handle alone is not enough")
	assert_false(rack.is_on())
	rack.set_input(handle, false)
	rack.set_input(pedal, true)
	assert_signal_emit_count(rack, "sputtered", 1, "a pedal going down is not a failed start")
	rack.set_input(handle, true)
	assert_true(rack.is_on(), "with everything on it runs")
	assert_signal_emit_count(rack, "sputtered", 1, "and a start that works is not a cough")
	await wait_seconds(0.5)  # short: the angle wraps round once the fan is at speed
	assert_gt(absf(rack.find_child("spin", true, false).rotation.y), 0.5, "its fan turns")
