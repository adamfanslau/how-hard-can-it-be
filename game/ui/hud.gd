class_name Hud
extends CanvasLayer
## What is on screen during a shift: the job sheet card at the start, the
## checklist, the note a member of staff left, what the hero is carrying, the
## prompt for whatever the hero can use, and the banner at the end. Built from
## the pieces in UiKit.
##
## When the player has got nowhere for a while, the member of staff adds a PS
## to their note: a hint for the next thing to do.

const EDGE: int = 22
## How long without ticking anything off before a hint is given, in seconds.
const HINT_AFTER: float = 90.0
## How long after the first stage is done the second note lands: once the
## machine has had its moment.
const SECOND_AFTER: float = 2.4
const CONFETTI: Array[Color] = [UiKit.CORAL, UiKit.TEAL, UiKit.LILAC, UiKit.WHITE, UiKit.MINT]

var _hero: Hero
var _mission: Mission
var _tracker: MissionTracker
var _note: PanelContainer
## The second stage's note, once it has arrived, and where the notes go.
var _second_note: PanelContainer
var _side: VBoxContainer
var _card_note: Control
var _lines: Array[Control] = []
## How long since anything was ticked off, counted only while the player can play.
var _stuck: float = 0.0
## The objective the note's PS is about, or -1, and how many of its hints are out.
var _hinted: int = -1
var _hints_given: int = 0
var _keys: KeyCaps
var _boxes: Array[TickBox] = []
var _prompt: PanelContainer
var _prompt_words: Label
var _held: PanelContainer
var _held_words: Label
var _held_icon: TextureRect
var _held_item: Carryable
var _card: Control
var _card_button: Button
var _banner: Control
var _confetti: CPUParticles2D


## Call once from the level, after its nodes are ready. `has_next` says
## whether another shift follows this one; `with_card` whether the shift
## starts with its job sheet on screen.
func bind(
	hero: Hero, tracker: MissionTracker, has_next: bool = false, with_card: bool = true
) -> void:
	_hero = hero
	_tracker = tracker
	_mission = tracker.mission
	_keys = KeyCaps.new()
	add_child(_keys)

	var side: VBoxContainer = UiKit.column(18)
	_side = side
	side.add_child(_checklist())
	if _mission.note != "":
		_note = UiKit.sticky(_mission.note, _mission.note_from, 190.0, 22)
		side.add_child(UiKit.tilted(_note, -3.0))
	_place(side, Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_BEGIN)
	_place(_held_chip(), Control.SIZE_SHRINK_END, Control.SIZE_SHRINK_BEGIN)
	_place(_hints(), Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_END)
	_place(_prompt_pill(), Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_END, 0, 18)
	_banner = _end_banner(has_next)
	_place(_banner, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_BEGIN, 70)
	_card = _job_card()
	add_child(_card)

	tracker.objective_changed.connect(_on_objective_changed)
	tracker.completed.connect(_on_completed)
	tracker.second_stage.connect(_on_second_stage)
	if with_card:
		open_card()


## Puts the job sheet on screen. The hero does not move while it is up.
func open_card() -> void:
	_card.show()
	_card.modulate.a = 0.0
	_card.create_tween().tween_property(_card, "modulate:a", 1.0, 0.16)
	Sfx.play(&"card_in")
	_hero.input_locked = true


func close_card() -> void:
	if not _card.visible:
		return
	_card.hide()
	Sfx.play(&"card_out")
	_card_button.text = "Back to work"
	_hero.input_locked = false


func is_card_open() -> bool:
	return _card.visible


## The words on the prompt at the bottom, or "" when there is none.
func prompt_text() -> String:
	return _prompt_words.text if _prompt.visible else ""


## The words on the chip that names what the hero carries, or "".
func held_text() -> String:
	return _held_words.text if _held.visible else ""


func is_ticked(index: int) -> bool:
	return _boxes[index].done


## True if that line of the checklist is on screen: a job of the second
## stage is not until its note arrives.
func is_listed(index: int) -> bool:
	return _lines[index].visible


## What the second note says, or "" while there is none.
func second_note_text() -> String:
	return _mission.second_note if _second_note else ""


## The PS on the note, or "" when there is none.
func hint_text() -> String:
	if _note == null or _hinted < 0:
		return ""
	return "P".repeat(_hints_given) + "S. " + _mission.objectives[_hinted].hints[_hints_given - 1]


## Adds a PS to the note about the next thing to do, or the next and plainer
## one if that thing already has a PS. Called when the player has been stuck
## for `HINT_AFTER`. Returns false when there is nothing more to say.
func give_hint() -> bool:
	if _note == null:
		return false
	var index: int = _mission.to_hint(_tracker.done(), _tracker.is_second())
	if index < 0:
		return false
	if index != _hinted:
		_hinted = index
		_hints_given = 0
	if _hints_given >= _mission.objectives[index].hints.size():
		return false
	_hints_given += 1
	UiKit.set_ps(_note_for(index), hint_text())
	Sfx.play(&"card_in")
	_hero.bubble(&"idea")
	_pop(_note_for(index))
	return true


## The note a job's PS goes on: the second one for a job of the second stage.
func _note_for(index: int) -> PanelContainer:
	return _second_note if _mission.objectives[index].late and _second_note else _note


func _pop(note: PanelContainer) -> void:
	note.pivot_offset = note.size / 2.0
	var pop: Tween = note.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(note, "scale", Vector2(1.12, 1.12), 0.12)
	pop.tween_property(note, "scale", Vector2.ONE, 0.3)


func _process(delta: float) -> void:
	if _hero == null:
		return
	if not _card.visible and not _banner.visible:
		_stuck += delta
		if _stuck >= HINT_AFTER:
			_stuck = 0.0
			give_hint()
	var words: String = ""
	if not _card.visible and not _hero.is_busy():
		if _hero.focus:
			words = _hero.focus.prompt_for(_hero)
		elif _hero.carrying:
			words = "Put the %s down" % _hero.carrying.kind
	_prompt_words.text = words
	_prompt.visible = words != ""

	if _hero.carrying != _held_item:
		_held_item = _hero.carrying
		_held.visible = _held_item != null
		if _held_item:
			var kind: String = _held_item.kind
			_held_words.text = "Carrying: %s" % kind
			_held_icon.texture = load(
				UiKit.SPRITES % ["icons", kind if UiKit.has_icon(kind) else "carry"]
			)


func _unhandled_input(event: InputEvent) -> void:
	if _card == null:
		return
	if _card.visible:
		for action: StringName in [&"interact", &"jump", &"briefing"]:
			if event.is_action_pressed(action):
				close_card()
				get_viewport().set_input_as_handled()
				return
	elif event.is_action_pressed(&"briefing") and not _banner.visible:
		open_card()


func _on_objective_changed(index: int, done: bool) -> void:
	if done and not _boxes[index].done:
		Sfx.play(&"tick")
		_stuck = 0.0
		if index == _hinted:
			# That is done: the PS about it goes.
			_hinted = -1
			_hints_given = 0
			UiKit.set_ps(_note_for(index), "")
	_boxes[index].done = done


## The first stage is done. After a moment the jobs of the second are added
## to the checklist and, unless they are done already, its note arrives.
func _on_second_stage() -> void:
	if Sfx.settled():
		await get_tree().create_timer(SECOND_AFTER).timeout
	var left: bool = false
	for index: int in _lines.size():
		if _mission.objectives[index].late:
			_lines[index].show()
			left = left or not _tracker.is_done(index)
	if not left or _mission.second_note == "" or _tracker.is_complete():
		return
	_second_note = UiKit.sticky(_mission.second_note, _mission.second_from, 190.0, 22)
	_side.add_child(UiKit.tilted(_second_note, 2.5))
	if _card_note:
		for old: Node in _card_note.get_children():
			old.queue_free()
		var on_card: PanelContainer = UiKit.sticky(
			_mission.second_note, _mission.second_from, 240.0
		)
		_card_note.add_child(UiKit.tilted(on_card, 2.0))
	_stuck = 0.0
	Sfx.play(&"card_in")
	_hero.bubble(&"dots", 1.2)
	_pop.call_deferred(_second_note)


func _on_completed() -> void:
	close_card()
	_banner.show()
	Sfx.play(&"complete")
	_confetti.position = Vector2(_banner.size.x / 2.0, 50.0)
	_confetti.restart()


## Adds `control` to the screen, pushed to a side or corner by its size flags.
func _place(
	control: Control,
	across: Control.SizeFlags,
	down: Control.SizeFlags,
	extra_top: int = 0,
	extra_bottom: int = 0
) -> void:
	control.size_flags_horizontal = across
	control.size_flags_vertical = down
	var frame: MarginContainer = UiKit.margin(
		control, EDGE, EDGE + extra_top, EDGE, EDGE + extra_bottom
	)
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(frame)


func _checklist() -> Control:
	var names: VBoxContainer = UiKit.column(-2)
	names.add_child(UiKit.label(_mission.heading(), 13, UiKit.text(700), UiKit.WHITE))
	names.add_child(UiKit.label(_mission.title, 24, UiKit.display(), UiKit.WHITE))
	var tasks: VBoxContainer = UiKit.column(8)
	for objective: Objective in _mission.objectives:
		var line: HBoxContainer = UiKit.row(10)
		var box: TickBox = TickBox.new()
		_boxes.append(box)
		line.add_child(box)
		var words: Label = UiKit.label(objective.text, 16)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.custom_minimum_size = Vector2(244.0, 0.0)
		line.add_child(words)
		line.visible = not objective.late or _tracker.is_second()
		_lines.append(line)
		tasks.add_child(line)
	var body: VBoxContainer = UiKit.column(0)
	body.add_child(UiKit.head(names, UiKit.TEAL))
	body.add_child(UiKit.margin(tasks, 14, 11, 14, 12))
	return UiKit.panel(body, UiKit.style())


func _held_chip() -> Control:
	_held_icon = UiKit.icon("carry", 30.0)
	_held_words = UiKit.label("", 15)
	var line: HBoxContainer = UiKit.row(8)
	line.add_child(_held_icon)
	line.add_child(_held_words)
	_held = UiKit.pill(line)
	_held.hide()
	return _held


func _hints() -> Control:
	var line: HBoxContainer = UiKit.row(8)
	var hints: Array[Array] = [
		[&"briefing", "Job sheet"], [&"reset", "Start again"], [&"pause", "Pause"]
	]
	for hint: Array in hints:
		line.add_child(_keys.cap(hint[0], 24.0))
		line.add_child(UiKit.label(hint[1], 13))
	return UiKit.pill(line)


func _prompt_pill() -> Control:
	_prompt_words = UiKit.label("", 20, UiKit.display())
	var line: HBoxContainer = UiKit.row(12)
	line.add_child(_keys.cap(&"interact", 38.0))
	line.add_child(_prompt_words)
	_prompt = UiKit.pill(line)
	_prompt.hide()
	return _prompt


func _end_banner(has_next: bool) -> Control:
	var headline: Label = UiKit.label("Shift complete!", 46, UiKit.display(700))
	headline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub: Label = UiKit.label("How hard was that?", 17)
	var words: VBoxContainer = UiKit.column(-4)
	words.add_child(headline)
	words.add_child(sub)
	var burst: StyleBoxFlat = UiKit.style(UiKit.YELLOW, 22, 5, Vector2(6.0, 8.0))
	burst.content_margin_left = 30.0
	burst.content_margin_right = 30.0
	burst.content_margin_top = 10.0
	burst.content_margin_bottom = 16.0

	var after: HBoxContainer = UiKit.row(8)
	if has_next:
		after.add_child(_keys.cap(&"next_shift", 28.0))
		after.add_child(UiKit.label("Next shift", 15))
	else:
		after.add_child(UiKit.label("  That was the last shift for now.", 15))
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(10.0, 0.0)
	after.add_child(gap)
	after.add_child(_keys.cap(&"reset", 28.0))
	after.add_child(UiKit.label("Do it again", 15))
	var choices: PanelContainer = UiKit.pill(after)
	choices.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	var stack: VBoxContainer = UiKit.column(24)
	var sign: Control = UiKit.tilted(UiKit.panel(words, burst), -2.0)
	sign.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(sign)
	stack.add_child(choices)
	stack.hide()

	_confetti = CPUParticles2D.new()
	_confetti.texture = load(UiKit.SPRITES % ["particles", "confetti"])
	_confetti.emitting = false
	_confetti.one_shot = true
	_confetti.amount = 56
	_confetti.lifetime = 2.2
	_confetti.explosiveness = 0.94
	_confetti.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_confetti.emission_rect_extents = Vector2(210.0, 12.0)
	_confetti.direction = Vector2.UP
	_confetti.spread = 75.0
	_confetti.gravity = Vector2(0.0, 620.0)
	_confetti.initial_velocity_min = 240.0
	_confetti.initial_velocity_max = 520.0
	_confetti.angular_velocity_min = -300.0
	_confetti.angular_velocity_max = 300.0
	_confetti.scale_amount_min = 0.26
	_confetti.scale_amount_max = 0.46
	var colours: Gradient = Gradient.new()
	colours.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var stops: PackedFloat32Array = []
	for index: int in CONFETTI.size():
		stops.append(float(index) / CONFETTI.size())
	colours.offsets = stops
	colours.colors = PackedColorArray(CONFETTI)
	_confetti.color_initial_ramp = colours
	stack.add_child(_confetti)
	return stack


## The job sheet: where the shift is, what the agency said, and the note.
func _job_card() -> Control:
	var number: Label = UiKit.label(str(_mission.number), 28, UiKit.display(700))
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var badge: PanelContainer = UiKit.panel(number, UiKit.style(UiKit.WHITE, 27, 4, Vector2.ZERO))
	badge.custom_minimum_size = Vector2(54.0, 54.0)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var names: VBoxContainer = UiKit.column(-4)
	names.add_child(UiKit.label(_mission.workplace.to_upper(), 13, UiKit.text(700)))
	names.add_child(UiKit.label(_mission.title, 30, UiKit.display(700)))
	var top: HBoxContainer = UiKit.row(14)
	top.add_child(badge)
	top.add_child(names)

	var words: Label = UiKit.label(_mission.briefing, 18)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size = Vector2(540.0, 0.0)
	var foot: HBoxContainer = UiKit.row(20)
	if _mission.note != "":
		# In a holder of its own: the second note takes its place when it comes.
		_card_note = HBoxContainer.new()
		_card_note.add_child(
			UiKit.tilted(UiKit.sticky(_mission.note, _mission.note_from, 240.0), -2.5)
		)
		foot.add_child(_card_note)
	var gap: Control = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(gap)
	_card_button = UiKit.button("Start shift")
	_card_button.pressed.connect(close_card)
	var go: HBoxContainer = UiKit.row(10)
	go.add_child(_keys.cap(&"interact", 38.0))
	go.add_child(_card_button)
	go.size_flags_vertical = Control.SIZE_SHRINK_END
	foot.add_child(go)
	var body: VBoxContainer = UiKit.column(20)
	body.add_child(words)
	body.add_child(foot)

	var sheet: VBoxContainer = UiKit.column(0)
	sheet.add_child(UiKit.head(top, UiKit.LILAC))
	sheet.add_child(UiKit.margin(body, 22, 16, 22, 24))
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(UiKit.NAVY, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.add_child(UiKit.panel(sheet, UiKit.style(UiKit.WHITE, 18, 4, Vector2(7.0, 9.0))))
	dim.add_child(centre)
	dim.hide()
	return dim
