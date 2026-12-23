extends "res://tests/shift_test.gd"
## The handling changes of Gate H: taking hold of a crate, pulling up onto a
## low ledge, the mark on what would be used, the drifting camera. Each is
## off unless asked for, and none may break a shift's scripted solution.

const HERO_SCENE: PackedScene = preload("res://actors/hero.tscn")
const SHIFTS: Array[String] = ["server_room", "airlock", "dish"]

var _input: Dictionary
var _temp: Hero


func before_each() -> void:
	Handling.turn_all(false)
	_input = {"move": Vector2.ZERO, "jump": false, "walk": false, "interact": false}


func after_each() -> void:
	Handling.turn_all(false)
	super.after_each()


func test_every_change_is_off_unless_asked_for() -> void:
	for what: StringName in Handling.ALL:
		assert_false(Handling.is_on(what), "%s is off" % what)
	Handling.turn(&"grab", true)
	assert_true(Handling.grab)
	assert_false(Handling.climb, "switching one on leaves the others")


func test_a_crate_cannot_be_taken_hold_of_while_that_is_off() -> void:
	var crate: Crate = await _room_with_crate()
	assert_false(crate.grip.can_interact(_temp), "no grip without the switch")
	await _press_use()
	assert_null(_temp.gripping())


func test_a_crate_is_taken_hold_of_pulled_pushed_and_let_go() -> void:
	Handling.grab = true
	var crate: Crate = await _room_with_crate()
	assert_eq(_temp.focus, crate.grip, "the crate's grip is what would be used")
	assert_eq(crate.grip.prompt_for(_temp), "Take hold of the crate")
	await _press_use()
	assert_eq(_temp.gripping(), crate, "the temp has hold of the crate")
	assert_eq(crate.grip.prompt_for(_temp), "Let go")
	assert_false(_temp.is_busy(), "holding a crate is not a clip to wait for")

	var crate_was: float = crate.position.z
	var temp_was: float = _temp.position.z
	_input.move = Vector2(0.0, 1.0)  # away from the crate: pull
	await wait_physics_frames(60)
	assert_gt(crate.position.z, crate_was + 0.5, "the crate came along")
	assert_almost_eq(
		crate.position.z - crate_was, _temp.position.z - temp_was, 0.05, "as far as the temp"
	)
	assert_eq(_temp.current_clip(), &"Pull" if Hero.lively else &"Push")

	_input.move = Vector2(1.0, 0.0)  # sideways does nothing
	var side_was: float = _temp.position.x
	await wait_physics_frames(20)
	assert_almost_eq(_temp.position.x, side_was, 0.01, "no going sideways with a crate in hand")
	assert_eq(_temp.gripping(), crate)

	crate_was = crate.position.z
	_input.move = Vector2(0.0, -1.0)
	await wait_physics_frames(60)
	assert_lt(crate.position.z, crate_was - 0.5, "pushed back again")
	assert_eq(_temp.current_clip(), &"Push")

	_input.move = Vector2.ZERO
	await _press_use()
	assert_null(_temp.gripping(), "the interact key lets go")


func test_a_short_hop_at_a_low_block_ends_on_top_of_it() -> void:
	Handling.climb = true
	assert_almost_eq(await _hop_at_block(0.6), 0.6, 0.03, "pulled up onto a crate-high block")


func test_without_the_switch_a_short_hop_falls_back() -> void:
	assert_almost_eq(await _hop_at_block(0.6), 0.0, 0.03, "back on the floor")


func test_nothing_higher_than_a_crate_is_climbed() -> void:
	Handling.climb = true
	assert_almost_eq(await _hop_at_block(0.9), 0.0, 0.03, "a 0.9 m block stays out of reach")


func test_what_would_be_used_is_marked_and_unmarked() -> void:
	Handling.mark = true
	var crate: Crate = await _room_with_crate()
	var lever: Lever = Lever.new()
	lever.position = Vector3(0.9, 0.0, 0.9)
	add_child_autofree(lever)
	_temp.position = Vector3(0.9, 0.0, 1.6)
	await wait_physics_frames(4)
	await wait_process_frames(2)
	assert_eq(_temp.focus, lever)
	assert_eq(_temp.mark().marked(), lever, "the lever is marked")
	var lined: int = 0
	var meshes: Array[Node] = lever.find_children("*", "MeshInstance3D", true, false)
	for mesh: MeshInstance3D in meshes:
		var line: StandardMaterial3D = mesh.material_overlay as StandardMaterial3D
		if line and line.albedo_color.is_equal_approx(FocusMark.COLOUR):
			lined += 1
	assert_gt(lined, 0, "its outline is yellow")
	_temp.position = Vector3(6.0, 0.0, 6.0)
	await wait_physics_frames(4)
	await wait_process_frames(2)
	assert_null(_temp.mark().marked(), "nothing in reach, nothing marked")
	for mesh: MeshInstance3D in meshes:
		var line: StandardMaterial3D = mesh.material_overlay as StandardMaterial3D
		assert_false(
			line != null and line.albedo_color.is_equal_approx(FocusMark.COLOUR),
			"the lever has its own outline back"
		)
	assert_not_null(crate)


func test_a_ring_shows_where_a_carried_thing_would_go() -> void:
	Handling.mark = true
	await _room_with_crate()
	_temp.position = Vector3(5.0, 0.0, 5.0)
	var fuse: Carryable = Carryable.new()
	add_child_autofree(fuse)
	await wait_physics_frames(3)
	assert_false(_temp.mark().shows_drop(), "no ring with empty hands")
	_temp.pick_up(fuse, true)
	await wait_physics_frames(3)
	await wait_process_frames(2)
	assert_true(_temp.mark().shows_drop(), "a ring while carrying")
	var spot: Vector3 = _temp.drop_spot()
	_temp.put_down()
	assert_almost_eq(fuse.global_position.distance_to(spot), 0.0, 0.01, "and that is where it goes")


func test_the_camera_drifts_behind_only_when_asked_and_never_for_a_script() -> void:
	await _room_with_crate()
	var camera: FollowCamera = FollowCamera.new()
	camera.target = _temp
	add_child_autofree(camera)
	await wait_physics_frames(2)
	var steering: Callable = _temp.autopilot
	_temp.autopilot = Callable()
	_temp.velocity = Vector3(2.0, 0.0, 0.0)  # going to the right of the screen
	assert_lt(camera.drift_towards(0.1), 0.0, "the camera comes round to look the same way")
	_temp.velocity = Vector3(0.0, 0.0, 2.0)  # coming straight at the camera
	assert_eq(camera.drift_towards(0.1), 0.0, "but not when the temp comes towards it")
	_temp.velocity = Vector3(2.0, 0.0, 0.0)
	_temp.autopilot = steering
	assert_eq(camera.drift_towards(0.1), 0.0, "and not while a script steers")
	_temp.velocity = Vector3.ZERO


func test_every_shift_is_still_solved_with_all_of_it_on() -> void:
	for shift: String in SHIFTS:
		Handling.turn_all(true)
		await load_level(load("res://levels/%s.tscn" % shift))
		assert_true(await play_solution(), "%s: the scripted run reached its last step" % shift)
		var tracker: MissionTracker = part("Tracker")
		assert_true(tracker.is_complete(), "%s is complete" % shift)
		_level.free()
		await wait_physics_frames(2)


## A floor, a crate at the middle and the temp just south of it, facing it.
func _room_with_crate() -> Crate:
	add_child_autofree(Kit.blocker(Vector3(40.0, 0.2, 40.0), Vector3(0.0, -0.1, 0.0)))
	var crate: Crate = Crate.new()
	add_child_autofree(crate)
	_temp = HERO_SCENE.instantiate()
	_temp.autopilot = func() -> Dictionary: return _input
	_temp.position = Vector3(0.0, 0.0, 0.4 + Hero.RADIUS + 0.15)
	_temp.rotation.y = PI
	add_child_autofree(_temp)
	await wait_physics_frames(6)
	return crate


func _press_use() -> void:
	_input.interact = true
	await wait_physics_frames(2)
	_input.interact = false
	await wait_physics_frames(4)


## Walks the temp into a block of this height with the shortest tap of the
## jump key, which is not enough to land on a crate,
## and returns how high it stands a while later.
func _hop_at_block(height: float) -> float:
	add_child_autofree(Kit.blocker(Vector3(40.0, 0.2, 40.0), Vector3(0.0, -0.1, 0.0)))
	add_child_autofree(Kit.blocker(Vector3(2.0, height, 8.0), Vector3(0.0, height / 2.0, -5.0)))
	_temp = HERO_SCENE.instantiate()
	_temp.autopilot = func() -> Dictionary: return _input
	_temp.position = Vector3(0.0, 0.0, -0.6)
	add_child_autofree(_temp)
	await wait_physics_frames(6)
	_input.move = Vector2(0.0, -1.0)
	await wait_physics_frames(12)
	_input.jump = true
	await wait_physics_frames(1)
	_input.jump = false
	await wait_physics_frames(45)
	_input.move = Vector2.ZERO
	await wait_physics_frames(10)
	return _temp.position.y
