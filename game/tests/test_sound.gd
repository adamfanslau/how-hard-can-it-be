extends GutTest
## The sound effects and the music: every sound the game can ask for exists,
## the looping ones loop, and the music's tracks take turns.

const FOLDER: String = "res://assets/audio/sfx"


func test_every_sound_has_its_file() -> void:
	for sound: StringName in Sfx.SOUNDS:
		var stream: AudioStream = Sfx.stream_for(sound)
		assert_true(stream is AudioStreamWAV, "%s loads as a sound" % sound)
		assert_gt(stream.get_length(), 0.03, "%s is not empty" % sound)


func test_no_sound_file_is_left_over() -> void:
	# A file here that Sfx does not list was dropped from one place and not the other.
	for file: String in DirAccess.get_files_at(FOLDER):
		if file.ends_with(".wav"):
			assert_true(
				Sfx.SOUNDS.has(StringName(file.get_basename())), "%s is listed in Sfx" % file
			)


func test_looping_sounds_loop_and_the_rest_do_not() -> void:
	for sound: StringName in Sfx.SOUNDS:
		var stream: AudioStreamWAV = Sfx.stream_for(sound)
		var loops: bool = stream.loop_mode == AudioStreamWAV.LOOP_FORWARD
		assert_eq(loops, Sfx.LOOPS.has(sound), "%s loops only if it is in LOOPS" % sound)
		if loops:
			assert_almost_eq(stream.loop_end / 44100.0, stream.get_length(), 0.01)


func test_the_game_has_a_music_bus_under_the_effects() -> void:
	var music: int = AudioServer.get_bus_index(Sfx.MUSIC_BUS)
	assert_gt(music, 0, "there is a music bus")
	assert_gt(AudioServer.get_bus_index(Sfx.BUS), 0, "there is an effects bus")
	assert_lt(AudioServer.get_bus_volume_db(music), 0.0, "the music is turned down")


func test_two_tracks_take_turns() -> void:
	var both: Array[bool] = [true, true]
	assert_eq(Music.following(-1, both), 0, "the first track starts")
	assert_eq(Music.following(0, both), 1, "then the second")
	assert_eq(Music.following(1, both), 0, "then the first again")


func test_one_track_hands_over_to_the_next_without_a_dip() -> void:
	assert_eq(Music.blend_levels(0.0), Vector2(1.0, 0.0), "at first only the old track")
	assert_almost_eq(Music.blend_levels(1.0).x, 0.0, 0.001, "at the end only the new one")
	assert_almost_eq(Music.blend_levels(1.0).y, 1.0, 0.001)
	for done: float in [0.1, 0.25, 0.5, 0.75, 0.9]:
		var levels: Vector2 = Music.blend_levels(done)
		assert_between(levels.length(), 0.85, 1.0, "about as loud as one track at %.2f" % done)
	assert_lt(Music.blend_levels(0.9).x, 0.03, "the old track is all but gone before it stops")
	assert_false(Music.is_time_to_blend(30.0, 60.0), "not in the middle of a track")
	assert_true(Music.is_time_to_blend(60.0 - Music.BLEND, 60.0), "but before it stops dead")
	assert_false(Music.is_time_to_blend(5.0, 6.0), "a very short track is played to its end")


func test_a_missing_track_is_skipped() -> void:
	assert_eq(Music.following(0, [true, false] as Array[bool]), 0, "the only track repeats")
	assert_eq(Music.following(-1, [false, true] as Array[bool]), 1)
	assert_eq(Music.following(0, [false, false] as Array[bool]), -1, "no tracks, no music")


func test_a_crate_scrapes_only_while_it_is_pushed() -> void:
	var floor_body: StaticBody3D = Kit.blocker(Vector3(6, 0.2, 6), Vector3(0, -0.1, 0))
	add_child_autofree(floor_body)
	var crate: Crate = Crate.new()
	add_child_autofree(crate)
	await wait_physics_frames(10)
	var scrape: AudioStreamPlayer = crate.get_child(crate.get_child_count() - 1)
	assert_false(scrape.playing, "a crate at rest is quiet")
	for frame: int in 5:
		crate.push(Vector3(0.01, 0, 0))
		await wait_physics_frames(1)
	assert_true(scrape.playing, "a pushed crate scrapes")
	await wait_physics_frames(20)
	assert_false(scrape.playing, "and stops when the pushing stops")


func test_the_music_is_there_and_credited() -> void:
	for path: String in Music.TRACKS:
		assert_true(ResourceLoader.exists(path), "%s is in the game" % path)
	var title: Title = load("res://ui/title.tscn").instantiate()
	add_child_autofree(title)
	await wait_physics_frames(2)  # the screen lays itself out a frame late
	var credits: Array[Node] = title.find_children("*", "Label", true, false).filter(
		func(label: Label) -> bool: return label.text.begins_with(Title.MUSIC_CREDIT)
	)
	assert_eq(credits.size(), 1, "the title screen credits the music")
	assert_true((credits[0] as Label).text.ends_with(Title.version()), "and says which version")
	assert_true(Title.version().begins_with("v0."), "the version comes from the project file")


func test_a_scenes_first_sound_is_heard_once_it_has_settled() -> void:
	# The clock runs from when the scene arrived, not from the first sound asked for.
	var before: Node = get_tree().current_scene
	var scene: Node = Node.new()
	get_tree().root.add_child(scene)
	get_tree().current_scene = scene
	assert_true(Sfx._settling(), "a scene that has just arrived is silent")
	Sfx._process(0.0)
	Sfx._process(Sfx.SETTLE + 0.1)
	assert_false(Sfx._settling(), "and is heard after it has settled")
	get_tree().current_scene = before
	scene.free()
