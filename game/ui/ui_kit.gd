class_name UiKit
extends RefCounted
## The look of everything flat on the screen: UI-B "Sticker", chosen at Gate 3.
## White panels with the navy line and a hard shadow, yellow for whatever can
## be pressed, and notes from staff as yellow sticky notes in handwriting.
## Screens are built from the pieces here and set no colours or fonts of
## their own. The colours match art/sprites/build_sprites.py.

const NAVY: Color = Color("1b2440")
const WHITE: Color = Color("ffffff")
const TEAL: Color = Color("1f9a8e")
const MINT: Color = Color("7fd1c4")
const CORAL: Color = Color("f2705c")
const LILAC: Color = Color("b7aceb")
const YELLOW: Color = Color("f7c948")
const SKY: Color = Color("a9d4f5")
const GREEN: Color = Color("3fb96b")
const STICKY: Color = Color("ffe36e")
const STICKY_INK: Color = Color("26304f")

const FONTS: String = "res://assets/fonts/%s.ttf"
const SPRITES: String = "res://assets/sprites/%s/%s.svg"

static var _fonts: Dictionary = {}


## Headings, buttons and key caps.
static func display(weight: int = 600) -> Font:
	return _font("fredoka", weight)


## Anything to read.
static func text(weight: int = 600) -> Font:
	return _font("figtree", weight)


## Handwriting, for notes left by staff.
static func hand() -> Font:
	return _font("caveat", 700)


static func label(words: String, font_size: int, font: Font = null, colour: Color = NAVY) -> Label:
	var result: Label = Label.new()
	result.text = words
	result.add_theme_font_override("font", font if font else text())
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", colour)
	return result


## The sticker panel: flat colour, navy line, hard shadow.
static func style(
	colour: Color = WHITE, radius: int = 18, border: int = 4, shadow: Vector2 = Vector2(5.0, 6.0)
) -> StyleBoxFlat:
	var result: StyleBoxFlat = StyleBoxFlat.new()
	result.bg_color = colour
	result.border_color = NAVY
	result.set_border_width_all(border)
	result.set_corner_radius_all(radius)
	result.anti_aliasing = true
	if shadow != Vector2.ZERO:
		result.shadow_color = NAVY
		result.shadow_size = 1
		result.shadow_offset = shadow
	return result


static func panel(content: Control, a_style: StyleBoxFlat) -> PanelContainer:
	var result: PanelContainer = PanelContainer.new()
	result.add_theme_stylebox_override("panel", a_style)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if content:
		result.add_child(content)
	return result


## A coloured strip across the top of a panel, with the navy line under it.
static func head(content: Control, colour: Color) -> PanelContainer:
	var a_style: StyleBoxFlat = StyleBoxFlat.new()
	a_style.bg_color = colour
	a_style.corner_radius_top_left = 14
	a_style.corner_radius_top_right = 14
	a_style.border_color = NAVY
	a_style.border_width_bottom = 4
	a_style.content_margin_left = 16.0
	a_style.content_margin_right = 16.0
	a_style.content_margin_top = 8.0
	a_style.content_margin_bottom = 12.0
	return panel(content, a_style)


## A pill: a panel with fully round ends and room for one line.
static func pill(content: Control, colour: Color = WHITE) -> PanelContainer:
	var a_style: StyleBoxFlat = style(colour, 24, 4, Vector2(4.0, 5.0))
	a_style.content_margin_left = 10.0
	a_style.content_margin_right = 20.0
	a_style.content_margin_top = 7.0
	a_style.content_margin_bottom = 7.0
	return panel(content, a_style)


static func margin(
	content: Control, left: int, top: int, right: int, bottom: int
) -> MarginContainer:
	var result: MarginContainer = MarginContainer.new()
	result.add_theme_constant_override("margin_left", left)
	result.add_theme_constant_override("margin_top", top)
	result.add_theme_constant_override("margin_right", right)
	result.add_theme_constant_override("margin_bottom", bottom)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if content:
		result.add_child(content)
	return result


static func row(separation: int = 10) -> HBoxContainer:
	var result: HBoxContainer = HBoxContainer.new()
	result.add_theme_constant_override("separation", separation)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result


static func column(separation: int = 8) -> VBoxContainer:
	var result: VBoxContainer = VBoxContainer.new()
	result.add_theme_constant_override("separation", separation)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result


## A key cap that shows which key or gamepad button does `action`. Make it
## with `KeyCaps.cap` and it follows the device the player last touched.
static func key_cap(action: StringName, side: float = 36.0) -> PanelContainer:
	var words: Label = label("", roundi(side * 0.5), display())
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var result: PanelContainer = panel(
		words, style(YELLOW, roundi(side * 0.3), 3, Vector2(0.0, 4.0))
	)
	result.custom_minimum_size = Vector2(side, side)
	result.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	result.set_meta(&"action", action)
	set_key_cap(result, false)
	return result


## Shows the keyboard key or the gamepad button on a key cap.
static func set_key_cap(cap: PanelContainer, pad: bool) -> void:
	var action: StringName = cap.get_meta(&"action")
	var side: float = cap.custom_minimum_size.y
	var glyph: String = Controls.glyph(action, pad)
	var is_round: bool = pad and glyph.length() == 1
	var colour: Color = YELLOW
	if is_round:
		colour = {"A": GREEN, "B": CORAL, "X": LILAC}.get(glyph, YELLOW)
	var a_style: StyleBoxFlat = style(
		colour, roundi(side * (0.5 if is_round else 0.3)), 3, Vector2(0.0, 4.0)
	)
	a_style.content_margin_left = 0.0 if glyph.length() == 1 else side * 0.3
	a_style.content_margin_right = a_style.content_margin_left
	cap.add_theme_stylebox_override("panel", a_style)
	(cap.get_child(0) as Label).text = glyph


## A big green button. It is for the mouse; the keys are handled by the screen.
static func button(words: String) -> Button:
	var result: Button = Button.new()
	result.text = words
	result.focus_mode = Control.FOCUS_NONE
	result.add_theme_font_override("font", display())
	result.add_theme_font_size_override("font_size", 22)
	for state: String in [
		"font_color", "font_hover_color", "font_pressed_color", "font_focus_color"
	]:
		result.add_theme_color_override(state, WHITE)
	for state: String in ["normal", "hover", "pressed"]:
		var lift: float = 2.0 if state == "pressed" else 6.0
		var a_style: StyleBoxFlat = style(
			GREEN.lightened(0.1) if state == "hover" else GREEN, 16, 4, Vector2(0.0, lift)
		)
		a_style.content_margin_left = 22.0
		a_style.content_margin_right = 22.0
		a_style.content_margin_top = 8.0
		a_style.content_margin_bottom = 9.0
		result.add_theme_stylebox_override(state, a_style)
	result.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return result


static func icon(name: String, side: float, folder: String = "icons") -> TextureRect:
	var result: TextureRect = TextureRect.new()
	result.texture = load(SPRITES % [folder, name])
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	result.custom_minimum_size = Vector2(side, side)
	result.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result


static func has_icon(name: String) -> bool:
	return ResourceLoader.exists(SPRITES % ["icons", name])


## A note left by a member of staff: a yellow sticky note in handwriting.
static func sticky(
	words: String, from: String, width: float = 250.0, font_size: int = 25
) -> PanelContainer:
	var note: Label = label(words, font_size, hand(), STICKY_INK)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(width, 0.0)
	note.add_theme_constant_override("line_spacing", -4)
	var sign_off: Label = label("– %s" % from, font_size - 3, hand(), STICKY_INK)
	sign_off.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var lines: VBoxContainer = column(0)
	lines.add_child(note)
	lines.add_child(sign_off)
	# Room for a PS, added later with `set_ps`.
	var after: Label = label("", font_size - 2, hand(), STICKY_INK)
	after.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	after.add_theme_constant_override("line_spacing", -4)
	after.hide()
	lines.add_child(after)
	var a_style: StyleBoxFlat = StyleBoxFlat.new()
	a_style.bg_color = STICKY
	a_style.set_corner_radius_all(2)
	a_style.shadow_color = Color(NAVY, 0.3)
	a_style.shadow_size = 3
	a_style.shadow_offset = Vector2(2.0, 4.0)
	a_style.content_margin_left = 16.0
	a_style.content_margin_right = 16.0
	a_style.content_margin_top = 14.0
	a_style.content_margin_bottom = 10.0
	return panel(lines, a_style)


## Writes a PS under the signature of a note made by `sticky`, or takes it
## away again with "".
static func set_ps(note: PanelContainer, words: String) -> void:
	var after: Label = note.get_child(0).get_child(2)
	after.text = words
	after.visible = words != ""


## Wraps `content` so that it can sit in a container turned by `degrees`.
## Containers undo the rotation of their own children, so the turned control
## goes inside a plain holder that keeps its size.
static func tilted(content: Control, degrees: float) -> Control:
	var holder: Control = Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(content)
	content.rotation_degrees = degrees
	var fit: Callable = func() -> void:
		holder.custom_minimum_size = content.size
		content.pivot_offset = content.size / 2.0
	content.resized.connect(fit)
	fit.call_deferred()
	return holder


static func _font(file: String, weight: int) -> Font:
	var key: String = "%s:%d" % [file, weight]
	if not _fonts.has(key):
		var variation: FontVariation = FontVariation.new()
		variation.base_font = load(FONTS % file)
		var tag: int = TextServerManager.get_primary_interface().name_to_tag("wght")
		variation.variation_opentype = {tag: weight}
		_fonts[key] = variation
	return _fonts[key]
