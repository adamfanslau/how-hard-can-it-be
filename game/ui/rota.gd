class_name Rota
extends Control
## The week's rota, between the title screen and a shift: a card for each
## day (`RotaCard`), layout RO-B of the mock-up in art/concepts/ui/rota.html.
## Finished shifts are stamped and can be done again, today's is open, and
## the rest wait their turn: `Progress` says which is which. A shift ends
## back here.
##
## `-- --done=2` shows the week after its first two shifts (see `Progress`).

## The player went on to a scene: a shift, or the arrival before the first.
signal entered(scene: String)
## The player went back to the title screen.
signal left

const TITLE: String = "res://ui/title.tscn"
## The first shift is arrived at: the van brings the temp, the first time.
const ARRIVAL: String = "res://levels/arrival.tscn"
## A wash over the street, so that the cards stand clear of it.
const WASH: Color = Color(0.8, 0.93, 0.9, 0.78)
## What the agency's note says, by how many shifts are finished.
const NOTES: Array[String] = [
	"Welcome to the week. Monday first. How hard can it be?",
	"One down. Try not to break anything on Tuesday.",
	"Two down. Try not to break anything on Wednesday.",
	"Three down, and nobody has rung us to complain. Yet.",
	"Four down. Friday is the big one. You'll see.",
	"That's the week. We've had worse. We'll be in touch.",
]
const NOTE_FROM: String = "the Agency"
## How long after the screen opens the stamp comes down on a shift that has
## just been finished: after the silence a new scene starts with.
const STAMP_AFTER: float = 0.7

var _cards: Array[RotaCard] = []
var _keys: KeyCaps
var _at: int = 0


func _ready() -> void:
	Controls.ensure()
	# Whichever shift comes next opens with its job sheet.
	Session.briefed = ""
	_keys = KeyCaps.new()
	add_child(_keys)
	add_child(StreetBackdrop.new())
	var wash: ColorRect = ColorRect.new()
	wash.color = WASH
	wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wash)

	var page: VBoxContainer = UiKit.column(0)
	page.add_child(_top())
	page.add_child(_gap(24.0))
	page.add_child(_week())
	page.add_child(_gap(30.0))
	page.add_child(_bar())
	var rest: Control = Control.new()
	rest.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(rest)
	page.add_child(_foot())
	var frame: MarginContainer = UiKit.margin(page, 44, 30, 44, 24)
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(frame)

	choose(mini(Progress.today(), _cards.size() - 1))
	var fresh: int = Shift.ORDER.find(Progress.fresh)
	Progress.fresh = ""
	if fresh >= 0:
		_stamp(_cards[fresh])


## The mission of a shift, by the name its file goes by beside the level.
static func mission_of(scene: String) -> Mission:
	return load(scene.trim_suffix(".tscn") + "_mission.tres") as Mission


## What the agency's note says with `done` shifts finished.
static func note_for(done: int) -> String:
	return NOTES[clampi(done, 0, NOTES.size() - 1)]


## Which card the player is on, by its place in the week.
func chosen() -> int:
	return _at


func card(index: int) -> RotaCard:
	return _cards[index]


## Moves to the card at `index`.
func choose(index: int) -> void:
	_at = clampi(index, 0, _cards.size() - 1)
	for other: int in _cards.size():
		if _cards[other].chosen != (other == _at):
			_cards[other].set_chosen(other == _at)


## Moves one card to the left (-1) or right (1), and stops at the ends.
func step(by: int) -> void:
	var to: int = clampi(_at + by, 0, _cards.size() - 1)
	if to != _at:
		Sfx.play(&"ui_move")
		choose(to)


## Clocks in to the shift the player is on, if it is open.
func enter() -> void:
	if not Progress.is_open(_at):
		_cards[_at].refuse()
		return
	var scene: String = Shift.ORDER[_at]
	if _at == 0 and not Progress.is_done(scene):
		scene = ARRIVAL
	Sfx.play(&"ui_select")
	entered.emit(scene)
	# Only when this is the scene being played, not a part of something else (a test).
	if get_tree().current_scene == self:
		get_tree().change_scene_to_file(scene)


## Back to the title screen.
func leave() -> void:
	left.emit()
	if get_tree().current_scene == self:
		get_tree().change_scene_to_file(TITLE)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"quit") or event.is_action_pressed(&"pause"):
		leave()
	elif event.is_action_pressed(&"move_left"):
		step(-1)
	elif event.is_action_pressed(&"move_right"):
		step(1)
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"jump"):
		enter()


func _stamp(on: RotaCard) -> void:
	on.hide_stamp()
	await get_tree().create_timer(STAMP_AFTER).timeout
	if is_instance_valid(on):
		on.thump()
		Sfx.play(&"tick")


## The heading on the left and the agency's note on the right.
func _top() -> Control:
	var kicker: Label = UiKit.label("THE AGENCY  ·  YOUR WEEK", 13, UiKit.text(700))
	kicker.modulate.a = 0.7
	var heading: VBoxContainer = UiKit.column(-2)
	heading.add_child(kicker)
	heading.add_child(UiKit.label("This week's rota", 50, UiKit.display(700)))
	heading.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var note: Control = UiKit.tilted(
		UiKit.sticky(note_for(Progress.count()), NOTE_FROM, 280.0, 24), 2.5
	)
	note.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var top: HBoxContainer = UiKit.row(0)
	top.add_child(heading)
	var between: Control = Control.new()
	between.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	between.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(between)
	top.add_child(UiKit.margin(note, 0, 0, 14, 0))
	return top


## The five cards, in the order of the week.
func _week() -> Control:
	var week: HBoxContainer = UiKit.row(4)
	week.alignment = BoxContainer.ALIGNMENT_CENTER
	var today: int = Progress.today()
	for index: int in Shift.ORDER.size():
		var scene: String = Shift.ORDER[index]
		var state: RotaCard.State = RotaCard.State.SHUT
		if Progress.is_done(scene):
			state = RotaCard.State.DONE
		elif index == today:
			state = RotaCard.State.TODAY
		var a_card: RotaCard = RotaCard.new(index, scene, mission_of(scene), state, _keys)
		a_card.pressed.connect(_on_card_pressed.bind(index))
		_cards.append(a_card)
		# A finished shift's card sits a little crooked, as stamped paper does.
		if state == RotaCard.State.DONE:
			week.add_child(UiKit.tilted(a_card, -1.2 if index % 2 == 0 else 1.0))
		else:
			week.add_child(a_card)
	return week


## A click moves to a card; a click on the card the player is on clocks in.
func _on_card_pressed(index: int) -> void:
	if index == _at:
		enter()
	else:
		Sfx.play(&"ui_move")
		choose(index)


## How far through the week the temp is.
func _bar() -> Control:
	var done: int = Progress.count()
	var bar: ProgressBar = ProgressBar.new()
	bar.max_value = Shift.ORDER.size()
	bar.value = done
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0.0, 16.0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", UiKit.style(UiKit.WHITE, 8, 3, Vector2.ZERO))
	bar.add_theme_stylebox_override("fill", UiKit.style(UiKit.GREEN, 8, 3, Vector2.ZERO))
	var count: Label = UiKit.label("%d of %d shifts done" % [done, Shift.ORDER.size()], 15)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var both: VBoxContainer = UiKit.column(6)
	both.add_child(bar)
	both.add_child(count)
	return UiKit.margin(both, 16, 0, 16, 0)


## The keys, in a pill at the bottom.
func _foot() -> Control:
	var keys: HBoxContainer = UiKit.row(8)
	keys.add_child(_keys.cap(&"move_left", 26.0))
	keys.add_child(_keys.cap(&"move_right", 26.0))
	keys.add_child(UiKit.label("Choose a shift", 14))
	keys.add_child(_gap(8.0))
	keys.add_child(_keys.cap(&"interact", 26.0))
	keys.add_child(UiKit.label("Clock in, or do one again", 14))
	keys.add_child(_gap(8.0))
	keys.add_child(_keys.cap(&"quit", 26.0))
	keys.add_child(UiKit.label("Back", 14))
	var pill: PanelContainer = UiKit.pill(keys)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return pill


func _gap(length: float) -> Control:
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(length, length)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap
