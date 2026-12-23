class_name PauseMenu
extends CanvasLayer
## The menu that stops a shift: carry on, start again, the two volumes, full
## screen, back to the title, quit. Opened and closed with the pause key. The
## game stands still while it is up; the music plays on.
##
## The menu changes the settings itself. What ends the shift it only reports,
## with `chosen`, and the shift does it.

## One of the `ENDS` was picked, and the game is running again.
signal chosen(what: StringName)

## The rows, top to bottom: what it is called, its icon, and what it does.
const ROWS: Array[Dictionary] = [
	{"id": &"carry_on", "words": "Carry on", "icon": "next"},
	{"id": &"start_again", "words": "Start again", "icon": "restart"},
	{"id": &"music", "words": "Music", "icon": "sound_on", "bus": &"Music"},
	{"id": &"effects", "words": "Sound effects", "icon": "sound_on", "bus": &"Sfx"},
	{"id": &"fullscreen", "words": "Full screen", "icon": "settings"},
	{"id": &"looks", "words": "Looks", "icon": "settings"},
	{"id": &"camera_speed", "words": "Camera speed", "icon": "settings"},
	{"id": &"camera_keys", "words": "Camera keys", "icon": "settings"},
	{"id": &"title", "words": "Back to the title", "icon": "exit"},
	{"id": &"quit", "words": "Quit", "icon": "power"},
]
## The rows that close the menu.
const ENDS: Array[StringName] = [&"carry_on", &"start_again", &"looks", &"title", &"quit"]
## Pressing the Looks row switches between the bold look and the simple one
## and starts the shift again, because a room is dressed for its look when it
## is loaded.
## The keys that press a row, and so must be let go before the game goes on:
## the temp would jump, or use whatever is in reach.
const PRESS: Array[StringName] = [&"interact", &"jump"]
const ROW_WIDTH: float = 430.0
const PIP: Vector2 = Vector2(13.0, 22.0)

var _keys: KeyCaps
var _screen: Control
var _rows: Array[PanelContainer] = []
var _pips: Dictionary = {}
var _icons: Dictionary = {}
var _values: Dictionary = {}
var _at: int = 0
## The row that was pressed, while its key is still held down.
var _pending: StringName = &""


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	Controls.ensure()
	_keys = KeyCaps.new()
	add_child(_keys)
	_screen = _build()
	_screen.hide()
	add_child(_screen)


func is_open() -> bool:
	return _screen.visible


## Stops the game and puts the menu up, with the first row picked.
func open() -> void:
	if is_open() or _pending != &"":
		return
	get_tree().paused = true
	_screen.show()
	_pick(0)
	_refresh()
	Sfx.play(&"card_in")


## The row that is picked, as its id.
func picked() -> StringName:
	return ROWS[_at]["id"]


## Moves the pick up (-1) or down (1), round the ends.
func step(by: int) -> void:
	_pick(posmod(_at + by, ROWS.size()))
	Sfx.play(&"ui_move")


## Turns the picked row's setting down (-1) or up (1). Other rows ignore it.
func change(by: int) -> void:
	var row: Dictionary = ROWS[_at]
	if row.has("bus"):
		Sfx.set_level(row["bus"], Sfx.level(row["bus"]) + by)
		Sfx.play(&"ui_move")
	elif row["id"] == &"fullscreen":
		WindowKeys.toggle()
	elif row["id"] == &"camera_speed":
		Sfx.set_camera(Sfx.camera_speed + by, Sfx.camera_swapped)
		Sfx.play(&"ui_move")
	elif row["id"] == &"camera_keys":
		Sfx.set_camera(Sfx.camera_speed, not Sfx.camera_swapped)
		Sfx.play(&"ui_move")
	_refresh()


## Does what the picked row says.
func press() -> void:
	var id: StringName = picked()
	if id == &"looks":
		Sfx.set_simple_looks(not ToonLook.is_simple())
	if ENDS.has(id):
		Sfx.play(&"ui_select" if id != &"carry_on" else &"card_out")
		_screen.hide()
		_pending = id
		_finish()
	elif id == &"fullscreen" or id == &"camera_keys":
		change(1)
	elif id == &"camera_speed":
		# Round again from the fastest to the slowest.
		var last: int = FollowCamera.SPEEDS.size() - 1
		change(-last if Sfx.camera_speed == last else 1)
	else:
		# A volume row: pressing it switches the sound off, or back on.
		var bus: StringName = ROWS[_at]["bus"]
		Sfx.set_level(bus, 0 if Sfx.level(bus) > 0 else Sfx.STEPS)
		Sfx.play(&"ui_move")
		_refresh()


func _process(_delta: float) -> void:
	if _pending != &"":
		_finish()


func _unhandled_input(event: InputEvent) -> void:
	if _pending != &"":
		return
	if not is_open():
		if event.is_action_pressed(&"pause"):
			open()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"pause"):
		_pick(0)
		press()
	elif event.is_action_pressed(&"move_forward", true):
		step(-1)
	elif event.is_action_pressed(&"move_back", true):
		step(1)
	elif event.is_action_pressed(&"move_left", true):
		change(-1)
	elif event.is_action_pressed(&"move_right", true):
		change(1)
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"jump"):
		press()
	get_viewport().set_input_as_handled()


## Lets the game go on once the key that pressed the row is up, then reports
## the row.
func _finish() -> void:
	for action: StringName in PRESS:
		if Input.is_action_pressed(action):
			return
	var id: StringName = _pending
	_pending = &""
	get_tree().paused = false
	chosen.emit(id)


func _pick(index: int) -> void:
	_at = index
	for row: int in _rows.size():
		var style: StyleBoxFlat = UiKit.style(
			UiKit.YELLOW if row == _at else UiKit.WHITE, 14, 3, Vector2(0.0, 4.0)
		)
		style.content_margin_left = 12.0
		style.content_margin_right = 14.0
		style.content_margin_top = 7.0
		style.content_margin_bottom = 7.0
		_rows[row].add_theme_stylebox_override("panel", style)


## Shows the settings as they are now.
func _refresh() -> void:
	for row: Dictionary in ROWS:
		var id: StringName = row["id"]
		if row.has("bus"):
			var level: int = Sfx.level(row["bus"])
			(_icons[id] as TextureRect).texture = load(
				UiKit.SPRITES % ["icons", "sound_on" if level > 0 else "sound_off"]
			)
			var pips: Array = _pips[id]
			for index: int in pips.size():
				var fill: Color = UiKit.NAVY if index < level else Color(UiKit.NAVY, 0.16)
				(pips[index] as ColorRect).color = fill
		elif id == &"fullscreen":
			(_values[id] as Label).text = "On" if WindowKeys.is_fullscreen() else "Off"
		elif id == &"looks":
			(_values[id] as Label).text = "Simple" if ToonLook.is_simple() else "Bold"
		elif id == &"camera_speed":
			(_values[id] as Label).text = FollowCamera.SPEED_NAMES[Sfx.camera_speed]
		elif id == &"camera_keys":
			(_values[id] as Label).text = "Swapped" if Sfx.camera_swapped else "Normal"


func _build() -> Control:
	var rows: VBoxContainer = UiKit.column(9)
	for index: int in ROWS.size():
		var row: PanelContainer = _row(index)
		_rows.append(row)
		rows.add_child(row)

	var keys: HBoxContainer = UiKit.row(8)
	var hints: Array[Array] = [
		[[&"move_forward", &"move_back"], "Choose"],
		[[&"move_left", &"move_right"], "Change"],
		[[&"interact"], "Press"],
	]
	for hint: Array in hints:
		for action: StringName in hint[0]:
			keys.add_child(_keys.cap(action, 24.0))
		var words: Label = UiKit.label(hint[1], 13)
		keys.add_child(words)
		var gap: Control = Control.new()
		gap.custom_minimum_size = Vector2(6.0, 0.0)
		keys.add_child(gap)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER

	var body: VBoxContainer = UiKit.column(16)
	body.add_child(rows)
	body.add_child(keys)
	var top: HBoxContainer = UiKit.row(12)
	top.add_child(UiKit.icon("pause", 34.0))
	top.add_child(UiKit.label("Paused", 30, UiKit.display(700)))
	var sheet: VBoxContainer = UiKit.column(0)
	sheet.add_child(UiKit.head(top, UiKit.MINT))
	sheet.add_child(UiKit.margin(body, 20, 16, 20, 16))

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(UiKit.NAVY, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.add_child(UiKit.panel(sheet, UiKit.style(UiKit.WHITE, 18, 4, Vector2(7.0, 9.0))))
	dim.add_child(centre)
	return dim


## One row: its icon and name, and for a setting what it is set to. It can be
## pointed at and clicked.
func _row(index: int) -> PanelContainer:
	var row: Dictionary = ROWS[index]
	var id: StringName = row["id"]
	var line: HBoxContainer = UiKit.row(12)
	var icon: TextureRect = UiKit.icon(row["icon"], 30.0)
	_icons[id] = icon
	line.add_child(icon)
	var words: Label = UiKit.label(row["words"], 21, UiKit.display())
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	if row.has("bus"):
		var pips: Array[ColorRect] = []
		var bar: HBoxContainer = UiKit.row(4)
		for step_index: int in Sfx.STEPS:
			var pip: ColorRect = ColorRect.new()
			pip.custom_minimum_size = PIP
			pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			pip.mouse_filter = Control.MOUSE_FILTER_STOP
			pip.gui_input.connect(_on_pip_input.bind(index, step_index + 1))
			pips.append(pip)
			bar.add_child(pip)
		_pips[id] = pips
		line.add_child(bar)
	elif not ENDS.has(id) or id == &"looks":
		var value: Label = UiKit.label("", 19, UiKit.display())
		_values[id] = value
		line.add_child(value)
	var result: PanelContainer = UiKit.panel(line, UiKit.style())
	result.custom_minimum_size = Vector2(ROW_WIDTH, 0.0)
	result.mouse_filter = Control.MOUSE_FILTER_STOP
	result.mouse_entered.connect(_pick.bind(index))
	result.gui_input.connect(_on_row_input.bind(index))
	return result


func _on_row_input(event: InputEvent, index: int) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		_pick(index)
		press()


## A click on a volume's bar sets the volume to that step.
func _on_pip_input(event: InputEvent, index: int, level: int) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		_pick(index)
		Sfx.set_level(ROWS[index]["bus"], level)
		Sfx.play(&"ui_move")
		_refresh()
		get_viewport().set_input_as_handled()
