extends GutTest
## Drives the hero with scripted input on a flat floor and checks that it
## moves, jumps and picks the right animation.

const HERO_SCENE: PackedScene = preload("res://actors/hero.tscn")

var _input: Dictionary
var _hero: Hero


func before_each() -> void:
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(40.0, 0.2, 40.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.1
	add_child_autofree(ground)

	_input = {"move": Vector2.ZERO, "jump": false, "walk": false}
	_hero = HERO_SCENE.instantiate()
	_hero.autopilot = func() -> Dictionary: return _input
	add_child_autofree(_hero)
	await wait_physics_frames(5)


func test_stands_still_and_idles() -> void:
	assert_true(_hero.is_on_floor(), "the hero stands on the floor")
	assert_eq(_hero.current_clip(), &"Idle")


func test_runs_then_walks() -> void:
	_input.move = Vector2(1.0, 0.0)
	await wait_physics_frames(40)
	assert_gt(_hero.position.x, 0.8, "the hero has moved to the right")
	assert_eq(_hero.current_clip(), &"Run")
	assert_almost_eq(Vector2(_hero.velocity.x, _hero.velocity.z).length(), Hero.RUN_SPEED, 0.05)
	_input.walk = true
	await wait_physics_frames(30)
	assert_eq(_hero.current_clip(), &"Walk")
	assert_almost_eq(Vector2(_hero.velocity.x, _hero.velocity.z).length(), Hero.WALK_SPEED, 0.05)


func test_jumps_and_lands() -> void:
	_input.jump = true
	await wait_physics_frames(8)
	assert_false(_hero.is_on_floor(), "the hero has left the floor")
	assert_gt(_hero.position.y, 0.3, "the hero is going up")
	await wait_physics_frames(90)
	assert_true(_hero.is_on_floor(), "the hero has come down")
	assert_almost_eq(_hero.position.y, 0.0, 0.02)


func test_holding_jump_goes_higher_than_tapping() -> void:
	var tap: float = await _jump_height(2)
	var hold: float = await _jump_height(40)
	assert_gt(hold, tap + 0.2, "a held jump (%.2f m) beats a tap (%.2f m)" % [hold, tap])
	assert_between(hold, 0.6, 0.9, "a full jump clears a 0.6 m block but not a 0.9 m one")


func test_emote_plays_once_and_blocks_a_second() -> void:
	assert_true(_hero.emote(&"Shrug", &"Puzzled"), "the emote starts")
	assert_true(_hero.is_busy())
	assert_eq(_hero.face.expression, &"Puzzled")
	assert_false(_hero.emote(&"Wave", &"Happy"), "a second emote has to wait")
	_input.move = Vector2(1.0, 0.0)
	await wait_physics_frames(10)
	assert_almost_eq(_hero.position.x, 0.0, 0.01, "the hero stands still while emoting")


func test_swaps_between_the_man_and_the_woman() -> void:
	_hero.set_build("woman")
	await wait_physics_frames(3)
	assert_eq(_hero.build, "woman")
	assert_eq(_hero.current_clip(), &"Idle", "the new model is animated")
	assert_not_null(HeroFace.find_face_mesh(_hero), "the new model has a face")
	_input.move = Vector2(0.0, 1.0)
	await wait_physics_frames(30)
	assert_eq(_hero.current_clip(), &"Run", "and it still moves")


func test_controls_register_every_action() -> void:
	Controls.ensure()
	for action: StringName in Controls.KEYS:
		assert_true(InputMap.has_action(action), "action %s exists" % action)
		assert_gt(InputMap.action_get_events(action).size(), 0, "action %s has a key" % action)


func _jump_height(frames_held: int) -> float:
	var highest: float = 0.0
	_input.jump = true
	for frame: int in 80:
		if frame == frames_held:
			_input.jump = false
		await wait_physics_frames(1)
		highest = maxf(highest, _hero.position.y)
	_input.jump = false
	return highest
