extends "res://tests/shift_test.gd"
## The screens: the title's pick, the job sheet card, the checklist, the chip
## for what is carried, the prompt and the reaction bubbles.

const SERVER_ROOM: PackedScene = preload("res://levels/server_room.tscn")
const TITLE: PackedScene = preload("res://ui/title.tscn")


func before_each() -> void:
	Session.briefed = ""
	Session.build = "man"


func after_each() -> void:
	super.after_each()
	Input.action_release(&"move_right")
	Session.build = "man"


func test_every_shift_has_a_job_sheet_and_a_note() -> void:
	for index: int in Shift.ORDER.size():
		var level: Node = (load(Shift.ORDER[index]) as PackedScene).instantiate()
		var mission: Mission = level.get_node("Tracker").mission
		assert_eq(mission.number, index + 1, "%s is shift %d" % [mission.title, index + 1])
		assert_ne(mission.workplace, "", "%s has a workplace" % mission.title)
		assert_false(mission.workplace.begins_with("Shift"), "the workplace is the company only")
		assert_ne(mission.briefing, "", "%s has a briefing" % mission.title)
		assert_ne(mission.note, "", "%s has a note from staff" % mission.title)
		assert_ne(mission.note_from, "", "the note in %s is signed" % mission.title)
		level.free()


func test_a_shift_opens_with_its_job_sheet_the_first_time_only() -> void:
	await load_level(SERVER_ROOM)
	var hud: Hud = part("Hud")
	assert_true(hud.is_card_open(), "the job sheet is up at the start")
	assert_true(_hero.input_locked, "and the hero waits")
	hud.close_card()
	assert_false(hud.is_card_open(), "closing it puts it away")
	assert_false(_hero.input_locked, "and frees the hero")

	_level.queue_free()
	await wait_physics_frames(2)
	await load_level(SERVER_ROOM)
	assert_false((part("Hud") as Hud).is_card_open(), "starting again goes straight to work")


func test_keys_do_nothing_while_the_job_sheet_is_up() -> void:
	await load_level(SERVER_ROOM)
	_hero.autopilot = Callable()
	var start: Vector3 = _hero.position
	Input.action_press(&"move_right")
	await wait_physics_frames(20)
	assert_almost_eq(_hero.position.x, start.x, 0.01, "the hero stays put behind the card")
	(part("Hud") as Hud).close_card()
	await wait_physics_frames(20)
	Input.action_release(&"move_right")
	assert_gt(_hero.position.x, start.x + 0.1, "and walks once it is closed")


func test_the_screen_names_what_the_hero_carries() -> void:
	await load_level(SERVER_ROOM)
	var hud: Hud = part("Hud")
	hud.close_card()
	assert_eq(hud.held_text(), "", "nothing carried, no chip")
	_hero.pick_up(part("Fuse"))
	await wait_physics_frames(3)
	assert_eq(hud.held_text(), "Carrying: fuse")
	assert_eq(
		hud.prompt_text(),
		"Put the fuse down",
		"with nothing in reach, the prompt offers to drop it"
	)
	assert_true(UiKit.has_icon("fuse"), "and there is an icon for it")


func test_the_checklist_ticks_what_is_done() -> void:
	await load_level(SERVER_ROOM)
	var hud: Hud = part("Hud")
	assert_false(hud.is_ticked(0), "the fuse box starts empty")
	_hero.pick_up(part("Fuse"))
	(part("FuseBox") as Socket).interact(_hero)
	await wait_physics_frames(3)
	assert_true(hud.is_ticked(0), "the fuse is in: first line ticked")
	assert_false(hud.is_ticked(1), "the rest are not")


func test_reaction_bubbles() -> void:
	await load_level(SERVER_ROOM)
	assert_eq(_hero.bubble_shown(), &"", "no bubble to start with")
	_hero.bubble(&"idea")
	assert_eq(_hero.bubble_shown(), &"idea")
	_hero.bubble(&"no_such_bubble")
	assert_eq(_hero.bubble_shown(), &"idea", "an unknown bubble changes nothing")
	for kind: StringName in Hero.BUBBLES.values():
		assert_true(
			ResourceLoader.exists(Hero.BUBBLE_SPRITES % kind), "there is a %s bubble" % kind
		)


func test_pressing_use_at_nothing_asks_a_question() -> void:
	await load_level(SERVER_ROOM)
	assert_null(_hero.focus, "nothing is in reach at the start")
	await play([["use"], ["wait", 0.2]], 5.0)
	assert_eq(_hero.bubble_shown(), &"question")


func test_the_pick_on_the_title_reaches_the_shift() -> void:
	var title: Title = TITLE.instantiate()
	add_child_autofree(title)
	await wait_physics_frames(3)
	title.choose("woman")
	assert_eq(Session.build, "woman")
	title.choose("nobody")
	assert_eq(Session.build, "woman", "an unknown pick changes nothing")
	title.queue_free()
	await wait_physics_frames(2)
	await load_level(SERVER_ROOM)
	assert_eq(_hero.build, "woman", "the shift starts with the hero that was picked")


func test_key_caps_name_the_key_or_the_gamepad_button() -> void:
	Controls.ensure()
	assert_eq(Controls.glyph(&"interact"), "F")
	assert_eq(Controls.glyph(&"jump"), "Space")
	assert_eq(Controls.glyph(&"fullscreen"), "Z")
	assert_eq(Controls.glyph(&"interact", true), "X")
	assert_eq(Controls.glyph(&"move_left", true), "A", "no button for it: the key is shown")


func test_every_font_has_its_licence_beside_it() -> void:
	var fonts: int = 0
	for file: String in DirAccess.get_files_at("res://assets/fonts"):
		if file.get_extension() != "ttf":
			continue
		fonts += 1
		var licence: String = "res://assets/fonts/%s-OFL.txt" % file.get_basename()
		assert_true(FileAccess.file_exists(licence), "%s has its licence file" % file)
	assert_gt(fonts, 0, "the fonts are there")


func test_a_box_pops_when_it_is_ticked_and_not_when_it_starts_ticked() -> void:
	var early: TickBox = TickBox.new()
	early.done = true
	add_child_autofree(early)
	assert_false(early.is_popping(), "a box that starts ticked just is ticked")
	var box: TickBox = TickBox.new()
	add_child_autofree(box)
	box.done = true
	assert_true(box.is_popping(), "ticking a box on screen makes it pop")
	await wait_seconds(TickBox.POP_SECONDS + 0.2)
	assert_false(box.is_popping(), "for a moment")
	assert_true(box.done)
