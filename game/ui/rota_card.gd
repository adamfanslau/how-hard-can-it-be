class_name RotaCard
extends MarginContainer
## One day on the rota: a picture of the room, the day, what the shift is
## called and where it is. A finished shift carries a green stamp, today's is
## bigger and has the Clock in button, and one that is still to come is grey
## under a padlock. The card the player is on is ringed in yellow.

## The card was clicked.
signal pressed

enum State { DONE, TODAY, SHUT }

const DAYS: Array[String] = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday"]
## Pictures of the rooms, made by `make rota-photos`.
const PHOTOS: String = "res://assets/photos/%s.jpg"
const FADED: Shader = preload("res://ui/faded.gdshader")
## The dot beside a workplace's name.
const PLACES: Dictionary = {
	"Clever Clogs AI": UiKit.TEAL,
	"Placebo Works": UiKit.LILAC,
	"Upwards Space Agency": UiKit.SKY,
}
## How wide a card is and how tall its picture, and the same for today's.
const SIZE: Vector2 = Vector2(200.0, 146.0)
const TODAY_SIZE: Vector2 = Vector2(250.0, 178.0)
## The navy line under the picture.
const LINE: float = 4.0
## How far today's card stands above the others.
const RAISE: int = 26
## The yellow ring round the card the player is on.
const RING: int = 6
const STAMP: float = 62.0
const PADLOCK: float = 58.0
const STATE_HEIGHT: float = 38.0
## How much of a card that is still to come shows through.
const SHUT_ALPHA: float = 0.55
const THUMP_SECONDS: float = 0.34

var state: State
var chosen: bool = false

var _ring: PanelContainer
var _face: PanelContainer
var _stamp: TextureRect
var _padlock: Control
var _state_row: HBoxContainer
var _keys: KeyCaps
var _day: int


## `day` is the shift's place in the week, from 0; `scene` its level.
func _init(day: int, scene: String, mission: Mission, a_state: State, keys: KeyCaps) -> void:
	state = a_state
	_keys = keys
	_day = day
	var today: bool = state == State.TODAY
	var room: Vector2 = TODAY_SIZE if today else SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	add_theme_constant_override("margin_top", 0 if today else RAISE)

	var column: VBoxContainer = UiKit.column(0)
	column.add_child(_picture(Progress.name_of(scene), room))
	var under: Control = Control.new()
	under.custom_minimum_size = Vector2(0.0, LINE)
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(under)
	var body: MarginContainer = UiKit.margin(_words(mission, today), 14, 10, 12, 12)
	column.add_child(body)

	var over: Control = Control.new()
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The line under the picture. It is a panel laid over the picture's edge
	# and not a plain rectangle, so that it stays smooth on a card that is tilted.
	var line: Panel = Panel.new()
	var navy: StyleBoxFlat = StyleBoxFlat.new()
	navy.bg_color = UiKit.NAVY
	navy.anti_aliasing = true
	line.add_theme_stylebox_override("panel", navy)
	line.position = Vector2(-1.0, room.y - 1.0)
	line.size = Vector2(room.x + 2.0, LINE + 1.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(line)
	over.add_child(_day_tag(today))
	if state == State.DONE:
		_stamp = UiKit.icon("tick", STAMP)
		_stamp.position = Vector2(room.x - STAMP - 6.0, room.y - STAMP * 0.72)
		_stamp.size = Vector2(STAMP, STAMP)
		_stamp.pivot_offset = _stamp.size / 2.0
		_stamp.rotation_degrees = -10.0
		over.add_child(_stamp)
	elif state == State.SHUT:
		_padlock = _lock()
		_padlock.position = Vector2((room.x - PADLOCK) / 2.0, (room.y - PADLOCK) / 2.0)
		over.add_child(_padlock)
		body.modulate.a = SHUT_ALPHA

	_face = UiKit.panel(column, UiKit.style())
	_face.add_child(over)
	_ring = PanelContainer.new()
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.add_child(_face)
	add_child(_ring)
	gui_input.connect(_on_gui_input)
	set_chosen(false)


## Rings the card, or takes the ring away, and says what pressing would do.
func set_chosen(value: bool) -> void:
	chosen = value
	var ring: StyleBoxFlat = StyleBoxFlat.new()
	ring.bg_color = UiKit.YELLOW if chosen else Color.TRANSPARENT
	ring.set_corner_radius_all(18 + RING)
	ring.set_content_margin_all(RING)
	ring.anti_aliasing = true
	if chosen:
		ring.shadow_color = UiKit.NAVY
		ring.shadow_size = 1
		ring.shadow_offset = Vector2(8.0, 10.0)
	_ring.add_theme_stylebox_override("panel", ring)
	# The ring casts the shadow of the card it is round.
	_face.add_theme_stylebox_override(
		"panel", UiKit.style(UiKit.WHITE, 18, 4, Vector2.ZERO if chosen else Vector2(5.0, 6.0))
	)
	for old: Node in _state_row.get_children():
		_state_row.remove_child(old)
		old.queue_free()
	match state:
		State.TODAY:
			_state_row.add_child(_go())
		State.DONE:
			if chosen:
				_state_row.add_child(_keys.cap(&"interact", 26.0))
				_state_row.add_child(UiKit.label("Do it again", 14))
			else:
				_state_row.add_child(UiKit.label("Done", 14))
		State.SHUT:
			_state_row.add_child(UiKit.label(waits_for(), 14))


## What a card that is still to come says: "After Wednesday".
func waits_for() -> String:
	return "After %s" % DAYS[clampi(_day - 1, 0, DAYS.size() - 1)]


## What the line under the workplace says now.
func state_text() -> String:
	var words: PackedStringArray = []
	for label: Node in _state_row.find_children("*", "Label", true, false):
		if not (label.get_parent().has_meta(&"action")):
			words.append((label as Label).text)
	return " ".join(words)


## Takes the stamp off for now: it is about to come down (`thump`).
func hide_stamp() -> void:
	if _stamp:
		_stamp.modulate.a = 0.0


## True if the card shows its stamp.
func is_stamped() -> bool:
	return _stamp != null and _stamp.modulate.a > 0.0


## The stamp comes down on a shift that has just been finished.
func thump() -> void:
	if _stamp == null:
		return
	_stamp.scale = Vector2(2.6, 2.6)
	_stamp.modulate.a = 0.0
	var fall: Tween = create_tween().set_parallel()
	fall.tween_property(_stamp, "scale", Vector2.ONE, THUMP_SECONDS).set_trans(Tween.TRANS_BACK)
	fall.tween_property(_stamp, "modulate:a", 1.0, THUMP_SECONDS * 0.4)


## The padlock shakes: this one is not open yet.
func refuse() -> void:
	if _padlock == null:
		return
	var rest: float = _padlock.position.x
	var shake: Tween = create_tween()
	for push: float in [7.0, -6.0, 4.0, -2.0, 0.0]:
		shake.tween_property(_padlock, "position:x", rest + push, 0.06)


func _on_gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()


## The room, cut to the round corners of the card's top.
func _picture(shift: String, room: Vector2) -> Control:
	var corners: StyleBoxFlat = StyleBoxFlat.new()
	corners.bg_color = UiKit.SKY
	corners.corner_radius_top_left = 14
	corners.corner_radius_top_right = 14
	corners.anti_aliasing = true
	var mask: Panel = Panel.new()
	mask.add_theme_stylebox_override("panel", corners)
	mask.custom_minimum_size = room
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not ResourceLoader.exists(PHOTOS % shift):
		return mask
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	var photo: TextureRect = TextureRect.new()
	photo.texture = load(PHOTOS % shift)
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	photo.set_anchors_preset(Control.PRESET_FULL_RECT)
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if state == State.SHUT:
		var fade: ShaderMaterial = ShaderMaterial.new()
		fade.shader = FADED
		photo.material = fade
		photo.modulate.a = 0.6
	mask.add_child(photo)
	return mask


func _words(mission: Mission, today: bool) -> Control:
	var title: Label = UiKit.label(mission.title, 26 if today else 21, UiKit.display())
	title.add_theme_constant_override("line_spacing", -4)
	var dot_style: StyleBoxFlat = UiKit.style(
		PLACES.get(mission.workplace, UiKit.MINT), 6, 2, Vector2.ZERO
	)
	dot_style.corner_detail = 8
	var dot: Panel = Panel.new()
	dot.add_theme_stylebox_override("panel", dot_style)
	dot.custom_minimum_size = Vector2(12.0, 12.0)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var where: HBoxContainer = UiKit.row(6)
	where.add_child(dot)
	where.add_child(UiKit.label(mission.workplace, 13))
	_state_row = UiKit.row(8)
	_state_row.custom_minimum_size = Vector2(0.0, STATE_HEIGHT)
	var words: VBoxContainer = UiKit.column(4)
	words.add_child(title)
	words.add_child(where)
	words.add_child(_state_row)
	return words


func _day_tag(today: bool) -> Control:
	var day: String = DAYS[clampi(_day, 0, DAYS.size() - 1)].left(3).to_upper()
	var words: Label = UiKit.label("%s · TODAY" % day if today else day, 14, UiKit.display(700))
	var style: StyleBoxFlat = UiKit.style(UiKit.WHITE, 9, 3, Vector2.ZERO)
	style.content_margin_left = 9.0
	style.content_margin_right = 9.0
	style.content_margin_top = 0.0
	style.content_margin_bottom = 1.0
	var tag: PanelContainer = UiKit.panel(words, style)
	tag.position = Vector2(8.0, 8.0)
	return tag


func _lock() -> Control:
	var disc: PanelContainer = UiKit.panel(
		UiKit.icon("lock", PADLOCK - 22.0),
		UiKit.style(UiKit.WHITE, roundi(PADLOCK / 2.0), 4, Vector2.ZERO)
	)
	disc.custom_minimum_size = Vector2(PADLOCK, PADLOCK)
	disc.size = Vector2(PADLOCK, PADLOCK)
	return disc


## The Clock in button of today's card: yellow, with the key that presses it.
func _go() -> Control:
	var inside: HBoxContainer = UiKit.row(8)
	inside.add_child(_keys.cap(&"interact", 26.0))
	inside.add_child(UiKit.label("Clock in", 18, UiKit.display(700)))
	var style: StyleBoxFlat = UiKit.style(UiKit.YELLOW, 14, 3, Vector2(0.0, 4.0))
	style.content_margin_left = 10.0
	style.content_margin_right = 14.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	var button: PanelContainer = UiKit.panel(inside, style)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return button
