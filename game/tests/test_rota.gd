extends GutTest
## The rota: the week as cards, choosing a shift and clocking in, and the
## stamp on a shift that has just been finished.

const ROTA: PackedScene = preload("res://ui/rota.tscn")
const TITLE: PackedScene = preload("res://ui/title.tscn")


func before_each() -> void:
	Progress.pretend(0)


func after_each() -> void:
	Progress.pretend(0)


func _rota() -> Rota:
	var rota: Rota = ROTA.instantiate()
	add_child_autofree(rota)
	return rota


func test_every_shift_has_a_card() -> void:
	assert_gte(RotaCard.DAYS.size(), Shift.ORDER.size(), "a day for every shift")
	assert_eq(Rota.NOTES.size(), Shift.ORDER.size() + 1, "a note for every state of the week")
	for index: int in Shift.ORDER.size():
		var scene: String = Shift.ORDER[index]
		var mission: Mission = Rota.mission_of(scene)
		assert_not_null(mission, "%s has its mission beside it" % scene)
		assert_eq(mission.number, index + 1)
		assert_true(RotaCard.PLACES.has(mission.workplace), "%s has a colour" % mission.workplace)
		assert_true(
			ResourceLoader.exists(RotaCard.PHOTOS % Progress.name_of(scene)),
			"%s has a picture" % scene
		)
		var level: Node = (load(scene) as PackedScene).instantiate()
		assert_eq(level.get_node("Tracker").mission, mission, "the same one the level uses")
		level.free()


func test_the_rota_shows_the_week() -> void:
	Progress.pretend(2)
	var rota: Rota = _rota()
	await wait_physics_frames(2)
	assert_eq(rota.card(0).state, RotaCard.State.DONE)
	assert_eq(rota.card(1).state, RotaCard.State.DONE)
	assert_eq(rota.card(2).state, RotaCard.State.TODAY)
	assert_eq(rota.card(3).state, RotaCard.State.SHUT)
	assert_eq(rota.card(4).state, RotaCard.State.SHUT)
	assert_eq(rota.chosen(), 2, "it opens on today's shift")
	assert_true(rota.card(2).chosen)
	assert_true(rota.card(0).is_stamped(), "a finished shift carries its stamp")
	assert_eq(rota.card(0).state_text(), "Done")
	assert_eq(rota.card(2).state_text(), "Clock in")
	assert_eq(rota.card(3).state_text(), "After Wednesday")
	assert_eq(rota.card(4).state_text(), "After Thursday")
	assert_eq(Rota.note_for(2), Rota.NOTES[2])
	var notes: Array[Node] = rota.find_children("*", "Label", true, false).filter(
		func(label: Label) -> bool: return label.text == Rota.NOTES[2]
	)
	assert_eq(notes.size(), 1, "the agency's note is the one for two shifts done")


func test_a_finished_week_opens_on_its_last_shift() -> void:
	Progress.pretend(Shift.ORDER.size())
	var rota: Rota = _rota()
	await wait_physics_frames(2)
	assert_eq(rota.chosen(), Shift.ORDER.size() - 1)
	assert_eq(rota.card(rota.chosen()).state_text(), "Do it again")


func test_choosing_a_shift_and_clocking_in() -> void:
	Progress.pretend(2)
	var rota: Rota = _rota()
	await wait_physics_frames(2)
	watch_signals(rota)
	rota.step(1)
	assert_eq(rota.chosen(), 3)
	assert_false(rota.card(2).chosen, "the ring moves with the choice")
	rota.enter()
	assert_signal_not_emitted(rota, "entered", "a shift that waits its turn cannot be started")
	rota.step(1)
	rota.step(1)
	assert_eq(rota.chosen(), 4, "the choice stops at the end of the week")
	rota.choose(2)
	rota.enter()
	assert_signal_emitted_with_parameters(rota, "entered", [Shift.ORDER[2]])
	rota.choose(1)
	assert_eq(rota.card(1).state_text(), "Do it again")
	rota.enter()
	assert_signal_emitted_with_parameters(rota, "entered", [Shift.ORDER[1]])


func test_the_keys_work_the_rota() -> void:
	Progress.pretend(2)
	var rota: Rota = _rota()
	await wait_physics_frames(2)
	watch_signals(rota)
	var press: InputEventAction = InputEventAction.new()
	press.pressed = true
	press.action = &"move_left"
	rota._unhandled_input(press)
	assert_eq(rota.chosen(), 1)
	press.action = &"interact"
	rota._unhandled_input(press)
	assert_signal_emitted_with_parameters(rota, "entered", [Shift.ORDER[1]])
	press.action = &"quit"
	rota._unhandled_input(press)
	assert_signal_emitted(rota, "left", "the way back to the title")


func test_a_click_chooses_a_card_and_a_second_clocks_in() -> void:
	Progress.pretend(1)
	var rota: Rota = _rota()
	await wait_physics_frames(2)
	watch_signals(rota)
	rota.card(0).pressed.emit()
	assert_eq(rota.chosen(), 0)
	assert_signal_not_emitted(rota, "entered")
	rota.card(0).pressed.emit()
	assert_signal_emitted_with_parameters(rota, "entered", [Shift.ORDER[0]])


func test_the_first_shift_starts_with_the_arrival_once() -> void:
	var rota: Rota = _rota()
	await wait_physics_frames(2)
	watch_signals(rota)
	rota.enter()
	assert_signal_emitted_with_parameters(rota, "entered", [Rota.ARRIVAL])
	assert_eq(Arrival.NEXT, Shift.ORDER[0], "which leads to the first shift")
	Progress.finish(Shift.ORDER[0])
	rota.choose(0)
	rota.enter()
	assert_signal_emitted_with_parameters(rota, "entered", [Shift.ORDER[0]])


func test_a_shift_just_finished_gets_its_stamp_on_the_rota() -> void:
	Progress.finish(Shift.ORDER[0])
	var rota: Rota = _rota()
	await wait_physics_frames(2)
	assert_eq(Progress.fresh, "", "the rota has taken note")
	assert_eq(rota.card(0).state, RotaCard.State.DONE)
	assert_false(rota.card(0).is_stamped(), "the stamp is still to come")
	await wait_seconds(Rota.STAMP_AFTER + RotaCard.THUMP_SECONDS + 0.2)
	assert_true(rota.card(0).is_stamped(), "and comes down")
	assert_eq(rota.chosen(), 1, "the next shift is today's")


func test_the_rota_brings_the_job_sheet_back() -> void:
	Session.briefed = Shift.ORDER[0]
	_rota()
	await wait_physics_frames(2)
	assert_eq(Session.briefed, "", "a shift entered from the rota opens with its job sheet")


func test_the_title_leads_to_the_rota() -> void:
	var title: Title = TITLE.instantiate()
	add_child_autofree(title)
	await wait_physics_frames(2)
	watch_signals(title)
	title.start()
	assert_signal_emitted(title, "started")
	assert_true(ResourceLoader.exists(Title.ROTA))
