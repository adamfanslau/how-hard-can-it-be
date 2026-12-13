class_name Hud
extends CanvasLayer
## What is on screen during a shift: the briefing, the checklist, the prompt for
## whatever the hero can use, and the banner at the end.

const INK: Color = Color("1b2440")
const TICK: Color = Color("3fb96b")
const EMPTY: Color = Color("9aa1ab")
const BRIEFING_SECONDS: float = 10.0

var _hero: Hero
var _tracker: MissionTracker
var _boxes: Array[ColorRect] = []
var _prompt: Label
var _prompt_panel: PanelContainer
var _briefing: PanelContainer
var _briefing_left: float = BRIEFING_SECONDS
var _banner: PanelContainer


## Call once from the level, after its nodes are ready. `has_next` says
## whether another shift follows this one.
func bind(hero: Hero, tracker: MissionTracker, has_next: bool = false) -> void:
	_hero = hero
	_tracker = tracker
	var mission: Mission = tracker.mission

	var list: VBoxContainer = VBoxContainer.new()
	list.add_child(_label(mission.workplace, 15))
	list.add_child(_label(mission.title, 24))
	for index: int in mission.objectives.size():
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var box: ColorRect = ColorRect.new()
		box.custom_minimum_size = Vector2(16.0, 16.0)
		box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		box.color = EMPTY
		_boxes.append(box)
		row.add_child(box)
		row.add_child(_label(mission.objectives[index].text, 17))
		list.add_child(row)
	var keys: Label = _label("B: job sheet    R: start again", 13)
	keys.modulate.a = 0.7
	list.add_child(keys)
	var checklist: PanelContainer = _panel(list)
	checklist.position = Vector2(16.0, 16.0)
	add_child(checklist)
	tracker.objective_changed.connect(_on_objective_changed)
	tracker.completed.connect(_on_completed)

	var words: Label = _label(mission.briefing, 18)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size = Vector2(520.0, 0.0)
	_briefing = _panel(words)
	_place(_briefing, Control.PRESET_CENTER_TOP, Vector2(0.0, 24.0))

	_prompt = _label("", 20)
	_prompt_panel = _panel(_prompt)
	_place(_prompt_panel, Control.PRESET_CENTER_BOTTOM, Vector2(0.0, -40.0))
	_prompt_panel.hide()

	var done: VBoxContainer = VBoxContainer.new()
	var headline: Label = _label("Shift complete!", 44)
	headline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	done.add_child(headline)
	var after: String = "N: next shift" if has_next else "That was the last shift for now."
	var sub: Label = _label("%s    R: do it again" % after, 18)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	done.add_child(sub)
	_banner = _panel(done)
	_place(_banner, Control.PRESET_CENTER_TOP, Vector2(0.0, 110.0))
	_banner.hide()


func _process(delta: float) -> void:
	if _hero == null:
		return
	_briefing_left -= delta
	if _briefing_left <= 0.0:
		_briefing.hide()
	var text: String = ""
	if _hero.focus:
		text = _hero.focus.prompt_for(_hero)
	elif _hero.carrying:
		text = "Put it down"
	_prompt.text = "F    %s" % text
	_prompt_panel.visible = text != "" and not _hero.is_busy()


func _on_objective_changed(index: int, done: bool) -> void:
	_boxes[index].color = TICK if done else EMPTY


func _on_completed() -> void:
	_briefing_left = 0.0
	_banner.show()


## B shows the job sheet again, or puts it away.
func _unhandled_input(event: InputEvent) -> void:
	if _briefing and event.is_action_pressed(&"briefing") and not _banner.visible:
		_briefing_left = 0.0 if _briefing.visible else BRIEFING_SECONDS
		_briefing.visible = not _briefing.visible


func _label(text: String, font_size: int) -> Label:
	var result: Label = Label.new()
	result.text = text
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", INK)
	return result


func _panel(content: Control) -> PanelContainer:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(1.0, 1.0, 1.0, 0.9)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(14.0)
	var result: PanelContainer = PanelContainer.new()
	result.add_theme_stylebox_override("panel", style)
	result.add_child(content)
	return result


func _place(panel: Control, preset: Control.LayoutPreset, offset: Vector2) -> void:
	add_child(panel)
	panel.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	if preset == Control.PRESET_CENTER_BOTTOM:
		panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.position += offset
