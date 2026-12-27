extends "res://tests/shift_test.gd"
## The pause menu, the volume settings, the hint on the note, and the street
## behind the title screen.

const SERVER_ROOM: PackedScene = preload("res://levels/server_room.tscn")
const TITLE: PackedScene = preload("res://ui/title.tscn")
const SAVED: String = "user://test_settings.cfg"


func before_each() -> void:
	Session.briefed = ""


func after_each() -> void:
	super.after_each()
	get_tree().paused = false
	Sfx.settings_path = ""
	for bus: StringName in [Sfx.BUS, Sfx.MUSIC_BUS]:
		Sfx.set_level(bus, Sfx.STEPS)
	if FileAccess.file_exists(SAVED):
		DirAccess.remove_absolute(SAVED)


func _menu() -> PauseMenu:
	return _level.find_children("*", "PauseMenu", false, false)[0]


func _volume(bus: StringName) -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus))


func test_the_menu_stops_the_game_and_carry_on_starts_it() -> void:
	await load_level(SERVER_ROOM)
	var menu: PauseMenu = _menu()
	watch_signals(menu)
	assert_false(menu.is_open(), "the menu is away at the start")
	menu.open()
	assert_true(menu.is_open())
	assert_true(get_tree().paused, "the game stands still behind it")
	assert_eq(menu.picked(), &"carry_on", "the first row is picked")
	menu.press()
	assert_false(menu.is_open(), "carry on puts it away")
	assert_false(get_tree().paused, "and the game goes on")
	assert_signal_emitted_with_parameters(menu, "chosen", [&"carry_on"])


func test_the_pause_key_opens_the_menu_and_closes_it() -> void:
	await load_level(SERVER_ROOM)
	var menu: PauseMenu = _menu()
	var key: InputEventAction = InputEventAction.new()
	key.action = &"pause"
	key.pressed = true
	menu._unhandled_input(key)
	assert_true(menu.is_open(), "the key opens it")
	var down: InputEventAction = InputEventAction.new()
	down.action = &"move_back"
	down.pressed = true
	menu._unhandled_input(down)
	assert_eq(menu.picked(), &"start_again", "down moves the pick")
	menu._unhandled_input(key)
	assert_false(menu.is_open(), "the key again carries on, whatever was picked")
	assert_false(get_tree().paused)


func test_the_game_waits_for_the_key_that_pressed_the_row() -> void:
	await load_level(SERVER_ROOM)
	var menu: PauseMenu = _menu()
	menu.open()
	Input.action_press(&"jump")
	menu.press()
	assert_true(get_tree().paused, "still paused while the key is down, or the temp would jump")
	Input.action_release(&"jump")
	menu._process(0.0)
	assert_false(get_tree().paused, "and off again once it is up")


func test_the_rows_that_end_the_shift_are_reported() -> void:
	await load_level(SERVER_ROOM)
	var menu: PauseMenu = _menu()
	watch_signals(menu)
	menu.open()
	menu.step(1)
	assert_eq(menu.picked(), &"start_again")
	menu.step(-2)
	assert_eq(menu.picked(), &"quit", "going up from the top comes round to the bottom")
	menu.step(-1)
	assert_eq(menu.picked(), &"rota")
	menu.press()
	assert_signal_emitted_with_parameters(menu, "chosen", [&"rota"])
	assert_false(get_tree().paused)


func test_the_menu_turns_the_music_down_and_off() -> void:
	await load_level(SERVER_ROOM)
	var menu: PauseMenu = _menu()
	menu.open()
	menu.step(2)
	assert_eq(menu.picked(), &"music")
	menu.change(-1)
	assert_eq(Sfx.level(Sfx.MUSIC_BUS), Sfx.STEPS - 1)
	assert_lt(_volume(Sfx.MUSIC_BUS), Sfx.MUSIC_DB, "the bus is quieter than it is mixed")
	assert_eq(_volume(Sfx.BUS), 0.0, "the effects are left alone")
	menu.change(1)
	menu.change(1)
	assert_eq(Sfx.level(Sfx.MUSIC_BUS), Sfx.STEPS, "it does not go past full")
	assert_almost_eq(_volume(Sfx.MUSIC_BUS), Sfx.MUSIC_DB, 0.01)
	menu.press()
	assert_eq(Sfx.level(Sfx.MUSIC_BUS), 0, "pressing a volume switches it off")
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(Sfx.MUSIC_BUS)))
	assert_true(menu.is_open(), "and the menu stays up")
	menu.press()
	assert_eq(Sfx.level(Sfx.MUSIC_BUS), Sfx.STEPS, "and pressing it again, back on")
	menu.step(-2)
	menu.press()


func test_the_volume_is_remembered() -> void:
	Sfx.settings_path = SAVED
	Sfx.set_level(Sfx.MUSIC_BUS, 4)
	Sfx.set_level(Sfx.BUS, 7)
	Sfx.settings_path = ""
	Sfx.set_level(Sfx.MUSIC_BUS, Sfx.STEPS)
	Sfx.set_level(Sfx.BUS, Sfx.STEPS)
	Sfx.settings_path = SAVED
	Sfx.load_levels()
	assert_eq(Sfx.level(Sfx.MUSIC_BUS), 4, "the music comes back as it was left")
	assert_eq(Sfx.level(Sfx.BUS), 7, "and the effects")
	assert_almost_eq(_volume(Sfx.BUS), Sfx.level_db(7), 0.01)


func test_every_job_on_every_shift_has_a_hint() -> void:
	for path: String in Shift.ORDER:
		var level: Node = (load(path) as PackedScene).instantiate()
		var mission: Mission = level.get_node("Tracker").mission
		for objective: Objective in mission.objectives:
			assert_gt(
				objective.hints.size(), 0, "%s: %s has a hint" % [mission.title, objective.text]
			)
		for id: StringName in mission.hint_order:
			var known: bool = false
			for objective: Objective in mission.objectives:
				known = known or objective.id == id
			assert_true(known, "%s: the hint order names a real job (%s)" % [mission.title, id])
		level.free()


func test_the_dish_is_hinted_crate_first() -> void:
	var level: Node = (load("res://levels/dish.tscn") as PackedScene).instantiate()
	var mission: Mission = level.get_node("Tracker").mission
	var none_done: Array[bool] = [false, false, false, false, false]
	assert_eq(mission.objectives[mission.to_hint(none_done)].id, &"brake")
	var crate_up: Array[bool] = [false, false, true, false, false]
	assert_eq(mission.objectives[mission.to_hint(crate_up)].id, &"fuse")
	# The dish runs, the door is still shut: before the second note comes the
	# hint is for the way out, and after it for the gears.
	var running: Array[bool] = [true, true, true, false, false]
	assert_eq(mission.objectives[mission.to_hint(running, false)].id, &"leave")
	assert_eq(mission.objectives[mission.to_hint(running, true)].id, &"sky")
	var all_done: Array[bool] = [true, true, true, true, true]
	assert_eq(mission.to_hint(all_done), -1, "nothing left to hint at")
	level.free()


func test_a_hint_is_a_ps_that_gets_plainer_and_goes_when_the_job_is_done() -> void:
	await load_level(SERVER_ROOM)
	var hud: Hud = part("Hud")
	hud.close_card()
	assert_eq(hud.hint_text(), "", "no PS at the start")
	assert_true(hud.give_hint())
	assert_true(hud.hint_text().begins_with("PS. The fuse"), hud.hint_text())
	assert_eq(_hero.bubble_shown(), &"idea")
	assert_true(hud.give_hint())
	assert_true(hud.hint_text().begins_with("PPS. "), "the second is a PPS: %s" % hud.hint_text())
	assert_false(hud.give_hint(), "and then there is no more to say")
	(part("Tracker") as MissionTracker)._on_changed(true, 0)
	assert_eq(hud.hint_text(), "", "with the fuse in, the PS about it goes")
	assert_true(hud.give_hint())
	assert_true(hud.hint_text().begins_with("PS. The breaker"), hud.hint_text())


func test_a_hint_comes_by_itself_but_not_while_the_job_sheet_is_up() -> void:
	await load_level(SERVER_ROOM)
	var hud: Hud = part("Hud")
	hud._stuck = Hud.HINT_AFTER - 0.05
	await wait_physics_frames(12)
	assert_eq(hud.hint_text(), "", "reading the job sheet is not being stuck")
	hud.close_card()
	await wait_physics_frames(12)
	assert_ne(hud.hint_text(), "", "after long enough at work with nothing ticked, a PS")


func test_the_street_is_behind_the_title() -> void:
	var title: Title = TITLE.instantiate()
	add_child_autofree(title)
	await wait_physics_frames(3)
	assert_not_null(title.find_child("shell_road", true, false), "the street is there")
	var van: Node3D = title.find_child("prop_van", true, false)
	assert_false(van.visible, "the van has not come yet")
	var street: StreetBackdrop = title.find_children("*", "StreetBackdrop", false, false)[0]
	assert_true(street.camera.current, "and the camera looks at it")


func test_escape_is_the_pause_key() -> void:
	Controls.ensure()
	assert_eq(Controls.glyph(&"pause"), "Esc")
	assert_eq(Controls.glyph(&"pause", true), "Start")
	assert_eq(Controls.glyph(&"next_shift", true), "RB")


func test_a_build_can_be_started_in_a_shift() -> void:
	assert_eq(Title.shift_asked(["--demo", "--shift=2"]), Shift.ORDER[1])
	assert_eq(Title.shift_asked(["--shift=9"]), "", "there is no ninth shift")
	assert_eq(Title.shift_asked(["--windowed"]), "", "not asked for: the title stays")


func test_escape_on_the_title_asks_to_quit() -> void:
	var title: Title = TITLE.instantiate()
	add_child_autofree(title)
	await wait_physics_frames(3)
	watch_signals(title)
	var key: InputEventAction = InputEventAction.new()
	key.action = &"quit"
	key.pressed = true
	title._unhandled_input(key)
	assert_signal_emitted(title, "quit_asked")
	assert_eq(Controls.glyph(&"quit"), "Esc")
	assert_eq(Controls.glyph(&"quit", true), "Back")


func test_the_camera_rows_set_how_the_camera_swings() -> void:
	var speed_was: int = Sfx.camera_speed
	var swapped_was: bool = Sfx.camera_swapped
	Sfx.set_camera(1, false)
	assert_eq(FollowCamera.swing(), 1.0, "normal speed, the usual way round")
	var menu: PauseMenu = PauseMenu.new()
	add_child_autofree(menu)
	await wait_process_frames(2)
	var ids: Array[StringName] = []
	for row: Dictionary in PauseMenu.ROWS:
		ids.append(row["id"])
	menu.open()
	menu.step(ids.find(&"camera_speed") - ids.find(menu.picked()))
	menu.change(1)
	assert_gt(FollowCamera.swing(), 1.0, "right on the row makes the camera faster")
	menu.change(1)
	assert_eq(Sfx.camera_speed, FollowCamera.SPEEDS.size() - 1, "and no faster than the fastest")
	menu.press()
	assert_lt(FollowCamera.swing(), 1.0, "pressing the row goes round to the slowest")
	menu.step(1)
	assert_eq(menu.picked(), &"camera_keys")
	menu.press()
	assert_lt(FollowCamera.swing(), 0.0, "the keys are the other way round")
	assert_true(menu.is_open(), "neither row closes the menu")
	Sfx.set_camera(speed_was, swapped_was)
