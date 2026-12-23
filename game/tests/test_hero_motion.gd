extends GutTest
## The livelier movement proposed at Gate A: borrowed clips and a body that
## reacts. The game does not use it unless asked.

const HERO: PackedScene = preload("res://actors/hero.tscn")


func test_the_temp_moves_the_lively_way_unless_asked() -> void:
	assert_true(Hero.lively, "A-B, chosen at Gate A")


func test_both_heroes_have_every_borrowed_clip_under_the_name_of_the_one_it_replaces() -> void:
	for build: String in Hero.MODELS:
		var model: Node3D = (load(Hero.MODELS[build]) as PackedScene).instantiate()
		add_child_autofree(model)
		var player: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
		var borrowed: int = 0
		for clip: String in player.get_animation_list():
			if not clip.ends_with(Hero.BORROWED):
				continue
			borrowed += 1
			var loops: bool = Hero.LOOPING.has(StringName(clip))
			var twin: String = clip.trim_suffix(Hero.BORROWED)
			if player.has_animation(twin):
				assert_eq(
					loops, Hero.LOOPING.has(StringName(twin)), "%s loops as %s" % [clip, twin]
				)
		assert_gt(borrowed, 8, "%s has its borrowed clips" % build)
		for clip: StringName in Hero.LOOPING:
			assert_true(player.has_animation(clip), "%s has no %s" % [build, clip])


func test_the_looping_clips_are_the_same_in_the_generator() -> void:
	var moves: String = FileAccess.get_file_as_string("res://../art/blender/lib/moves.py")
	if moves.is_empty():
		pending("the generators are not beside the game here")
		return
	var line: String = moves.get_slice("LOOPS = (", 1).get_slice(")", 0)
	var theirs: Array[String] = []
	for word: String in line.split(","):
		theirs.append(word.strip_edges().trim_prefix('"').trim_suffix('"'))
	var ours: Array[String] = []
	for clip: StringName in Hero.LOOPING:
		ours.append(String(clip))
	assert_eq(theirs, ours, "LOOPS in moves.py and LOOPING in hero.gd")


func test_the_body_leans_into_a_run_squashes_on_landing_and_comes_to_rest() -> void:
	var hero: Node3D = Node3D.new()
	add_child_autofree(hero)
	var motion: HeroMotion = HeroMotion.new()
	hero.add_child(motion)
	for i: int in 30:
		motion.move(1.0 / 60.0, Vector3(0.0, 0.0, Hero.RUN_SPEED), 0.0, true, null)
	assert_gt(motion.rotation.x, 0.03, "leaning forward at a run")
	motion.landed(6.0)
	var lowest: float = 1.0
	for i: int in 20:
		motion.move(1.0 / 60.0, Vector3.ZERO, 0.0, true, null)
		lowest = minf(lowest, motion.scale.y)
	assert_lt(lowest, 0.93, "squashed by the landing")
	for i: int in 240:
		motion.move(1.0 / 60.0, Vector3.ZERO, 0.0, true, null)
	assert_almost_eq(motion.scale, Vector3.ONE, Vector3.ONE * 0.01)
	assert_almost_eq(motion.rotation, Vector3.ZERO, Vector3.ONE * 0.01)


func test_the_hand_keyed_clips_can_still_be_asked_for() -> void:
	var hero: Hero = HERO.instantiate()
	add_child_autofree(hero)
	assert_eq(
		hero.current_clip(), &"Idle", "a borrowed clip goes by the name of the one it replaces"
	)
	assert_eq(hero._player.current_animation, "Idle_b")
	Hero.lively = false
	var plain: Hero = HERO.instantiate()
	add_child_autofree(plain)
	Hero.lively = true
	assert_eq(plain._player.current_animation, "Idle")
