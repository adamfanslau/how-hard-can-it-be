extends GutTest
## The arrival in the street: the van brings the temp, and any key skips it.

const ARRIVAL: PackedScene = preload("res://levels/arrival.tscn")


func test_the_van_brings_the_temp() -> void:
	var arrival: Arrival = ARRIVAL.instantiate()
	add_child_autofree(arrival)
	var hero: Hero = arrival.get_node("Hero")
	var van: Node3D = arrival.find_child("prop_van", true, false)
	assert_false(hero.visible, "the temp is in the van to begin with")
	assert_almost_eq(van.position.x, Arrival.VAN_FROM, 0.01, "and the van is up the road")
	await wait_seconds(3.4)
	assert_true(hero.visible, "the temp is out")
	assert_almost_eq(hero.position.y, 0.0, 0.05, "and standing on the pavement")
	assert_lt(hero.position.z, 3.0, "not in the road")
	assert_gt(van.position.x, 0.0, "the van is on its way")


func test_any_key_skips_it_once() -> void:
	var arrival: Arrival = ARRIVAL.instantiate()
	add_child_autofree(arrival)
	watch_signals(arrival)
	await wait_physics_frames(3)
	var press: InputEventAction = InputEventAction.new()
	press.action = &"jump"
	press.pressed = true
	arrival._unhandled_input(press)
	arrival._unhandled_input(press)
	assert_signal_emit_count(arrival, "finished", 1)


func test_it_ends_by_itself() -> void:
	var arrival: Arrival = ARRIVAL.instantiate()
	add_child_autofree(arrival)
	watch_signals(arrival)
	Autopilot.fast_forward(6.0)
	await wait_seconds(Arrival.LENGTH + 4.0)
	Autopilot.fast_forward(1.0)
	assert_signal_emit_count(arrival, "finished", 1)
