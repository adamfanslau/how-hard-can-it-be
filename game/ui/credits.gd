class_name Credits
extends Control
## Who and what the game is made of, on two pages: the credits, and the
## licences of the engine, of the work inside the engine and of the fonts, in
## full. The title screen's Credits leads here.
##
## What is named here must match what is in the game: a test compares `FONTS`
## with the font files and `BORROWED` with the folders in art/third_party.
## `-- --licences` opens on the second page, for a screenshot.

## The player went back to the title screen.
signal left

const TITLE: String = "res://ui/title.tscn"
## A wash over the street, so that the sheet stands clear of it.
const WASH: Color = Color(0.8, 0.93, 0.9, 0.78)
const COLUMN: float = 430.0
const PAGE: Vector2 = Vector2(930.0, 400.0)
## How fast the licences scroll while a key is held, in pixels a second.
const SCROLL: float = 700.0
const MADE_BY: Array[String] = [
	"Code, models, pictures and sound effects: Claude, Anthropic's AI model, with Claude Code.",
	"Directed and reviewed by a human, at every step.",
]
const MUSIC: Array[String] = [
	"“Level Up!”, parts 1 and 2. Music made with Suno.",
	"Suno owns the two tracks and lets them be used here because the game is free.",
]
const BUILT_WITH: Array[String] = [
	"Godot Engine runs the game.", "Blender made the models, from scripts."
]
## The fonts, by their files' names in assets/fonts.
const FONTS: Dictionary = {
	"fredoka": "Fredoka, by the Fredoka Project Authors",
	"figtree": "Figtree, by the Figtree Project Authors",
	"caveat": "Caveat, by the Caveat Project Authors",
}
const FONTS_TERMS: String = "All three under the SIL Open Font Licence 1.1."
## What was borrowed, by its folder in art/third_party.
const BORROWED: Dictionary = {
	"kaykit_animations": "How the temp moves: KayKit Character Animations, by Kay Lousberg",
	"kaykit_furniture":
	"A lamp, a cactus, books and picture frames: KayKit Furniture Bits, by Kay Lousberg",
	"ambientcg": "Wood, carpet, cloth, plaster, stone, card and metal: photographs from ambientCG",
}
const BORROWED_TERMS: String = "All given to the public domain (CC0) by their makers."
const YOURS: Array[String] = [
	"The code is under the MIT licence and the original artwork under CC BY 4.0.",
	"The music is under neither.",
]
const FONT_LICENCES: String = "res://assets/fonts/%s-OFL.txt"

var _keys: KeyCaps
var _credits: Control
var _licences: RichTextLabel
var _heading: Label
var _foot: HBoxContainer


func _ready() -> void:
	Controls.ensure()
	_keys = KeyCaps.new()
	add_child(_keys)
	add_child(StreetBackdrop.new())
	var wash: ColorRect = ColorRect.new()
	wash.color = WASH
	wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wash)

	var kicker: Label = UiKit.label(
		"HOW HARD CAN IT BE?  ·  %s" % Title.version().to_upper(), 13, UiKit.text(700), UiKit.WHITE
	)
	_heading = UiKit.label("Credits", 34, UiKit.display(700), UiKit.WHITE)
	var head_words: VBoxContainer = UiKit.column(-4)
	head_words.add_child(kicker)
	head_words.add_child(_heading)
	_credits = _credits_page()
	_credits.custom_minimum_size = PAGE
	_licences = _licences_page()
	_licences.hide()
	var pages: MarginContainer = UiKit.margin(null, 26, 20, 26, 22)
	pages.add_child(_credits)
	pages.add_child(_licences)
	var inside: VBoxContainer = UiKit.column(0)
	inside.add_child(UiKit.head(head_words, UiKit.TEAL))
	inside.add_child(pages)
	var sheet: PanelContainer = UiKit.panel(inside, UiKit.style())
	_foot = UiKit.row(8)
	var pill: PanelContainer = UiKit.pill(_foot)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var stack: VBoxContainer = UiKit.column(20)
	stack.add_child(sheet)
	stack.add_child(pill)
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(stack)
	add_child(centre)
	show_licences(OS.get_cmdline_user_args().has("--licences"))


func _process(delta: float) -> void:
	if _licences.visible:
		scroll(Input.get_axis(&"move_forward", &"move_back") * SCROLL * delta)


## True while the second page, the licences, is the one on show.
func is_on_licences() -> bool:
	return _licences.visible


## Shows the licences, or the credits again.
func show_licences(on: bool) -> void:
	if on and _licences.text == "":
		_licences.text = licence_text()
	_licences.visible = on
	_credits.visible = not on
	_heading.text = "Licences" if on else "Credits"
	for old: Node in _foot.get_children():
		_foot.remove_child(old)
		old.queue_free()
	if on:
		_foot.add_child(_keys.cap(&"move_forward", 26.0))
		_foot.add_child(_keys.cap(&"move_back", 26.0))
		_foot.add_child(UiKit.label("Scroll", 14))
		_foot.add_child(_gap())
	_foot.add_child(_keys.cap(&"interact", 26.0))
	_foot.add_child(UiKit.label("Credits" if on else "Licences", 14))
	_foot.add_child(_gap())
	_foot.add_child(_keys.cap(&"quit", 26.0))
	_foot.add_child(UiKit.label("Back", 14))


## Moves the licences up or down by `by` pixels.
func scroll(by: float) -> void:
	var bar: VScrollBar = _licences.get_v_scroll_bar()
	bar.value = clampf(bar.value + by, bar.min_value, bar.max_value)


## How far down the licences are scrolled, in pixels.
func scrolled() -> float:
	return _licences.get_v_scroll_bar().value


## Back to the title screen.
func leave() -> void:
	left.emit()
	# Only when this is the scene being played, not a part of something else (a test).
	if get_tree().current_scene == self:
		get_tree().change_scene_to_file(TITLE)


## Every licence the game is used under, as one long text: the engine's, the
## work inside the engine as the engine itself lists it, and the fonts'.
static func licence_text() -> String:
	var text: PackedStringArray = []
	text.append("This game is made with Godot Engine, which is used under this licence:\n")
	text.append(Engine.get_license_text())
	text.append("\n\nGodot Engine contains work by others, each under the licence named:\n")
	for work: Dictionary in Engine.get_copyright_info():
		text.append(work["name"])
		for part: Dictionary in work["parts"]:
			var by: String = ", ".join(PackedStringArray(part["copyright"]))
			text.append("    %s. Licence: %s" % [by, part["license"]])
	text.append("\n\nThose licences in full:")
	var licences: Dictionary = Engine.get_license_info()
	for licence: String in licences:
		text.append("\n\n%s\n\n%s" % [licence, licences[licence]])
	text.append("\n\nThe fonts, each with its licence:")
	for font: String in FONTS:
		text.append("\n\n%s\n" % FONTS[font])
		var file: String = FONT_LICENCES % font
		if FileAccess.file_exists(file):
			text.append(FileAccess.get_file_as_string(file))
	return "\n".join(text)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"quit") or event.is_action_pressed(&"pause"):
		leave()
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"jump"):
		Sfx.play(&"ui_move")
		show_licences(not is_on_licences())


## The first page: two columns of who and what.
func _credits_page() -> Control:
	var left_side: VBoxContainer = UiKit.column(20)
	left_side.add_child(_section("Made by", MADE_BY))
	left_side.add_child(_section("Music", MUSIC))
	left_side.add_child(_section("Built with", BUILT_WITH))
	left_side.add_child(_section("Yours to take apart", YOURS))
	var fonts: Array[String] = []
	fonts.assign(FONTS.values())
	fonts.append(FONTS_TERMS)
	var borrowed: Array[String] = []
	borrowed.assign(BORROWED.values())
	borrowed.append(BORROWED_TERMS)
	var right_side: VBoxContainer = UiKit.column(20)
	right_side.add_child(_section("Lettering", fonts))
	right_side.add_child(_section("Borrowed, with thanks", borrowed))
	var page: HBoxContainer = UiKit.row(48)
	page.add_child(left_side)
	page.add_child(right_side)
	return page


func _section(heading: String, lines: Array[String]) -> Control:
	var section: VBoxContainer = UiKit.column(3)
	section.add_child(UiKit.label(heading.to_upper(), 13, UiKit.text(800), UiKit.TEAL))
	for line: String in lines:
		var words: Label = UiKit.label(line, 16)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.custom_minimum_size = Vector2(COLUMN, 0.0)
		section.add_child(words)
	return section


## The second page: one long text to scroll through. It is filled in when it
## is first shown.
func _licences_page() -> RichTextLabel:
	var page: RichTextLabel = RichTextLabel.new()
	page.custom_minimum_size = PAGE
	page.scroll_active = true
	page.selection_enabled = false
	page.add_theme_font_override("normal_font", UiKit.text(500))
	page.add_theme_font_size_override("normal_font_size", 13)
	page.add_theme_color_override("default_color", UiKit.NAVY)
	# The bar at the side, in the game's colours.
	var bar: VScrollBar = page.get_v_scroll_bar()
	var track: StyleBoxFlat = UiKit.style(Color(UiKit.NAVY, 0.12), 5, 0, Vector2.ZERO)
	track.content_margin_left = 5.0
	track.content_margin_right = 5.0
	bar.add_theme_stylebox_override("scroll", track)
	for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(state, UiKit.style(UiKit.NAVY, 5, 0, Vector2.ZERO))
	return page


func _gap() -> Control:
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(8.0, 0.0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap
