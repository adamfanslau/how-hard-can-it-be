class_name Title
extends Control
## The first screen: the logo and the choice between the two temps, with the
## street outside the first workplace behind them (`StreetBackdrop`). The pick
## is kept in `Session.build`, where every shift reads it. Clock in leads to
## the rota.
##
## `-- --shift=2` on the command line goes straight on to that shift, and
## `-- --screen=rota` or `--screen=credits` to that screen. They are for
## checking a finished build, which cannot be told which scene to open.

## The player asked to leave the game.
signal quit_asked
## The player clocked in: the rota is next.
signal started
## The player asked who made all this.
signal credits_asked

const BUILDS: Array[String] = ["man", "woman"]
const NAMES: Dictionary = {"man": "Him", "woman": "Her"}
## The heroes are drawn at twice the size they are shown, to stay sharp.
const PHOTO: Vector2i = Vector2i(400, 520)
## Where "Clock in" leads: the rota, which shows the week and goes on to a shift.
const ROTA: String = "res://ui/rota.tscn"
const CREDITS: String = "res://ui/credits.tscn"
## The music is used on terms that ask for this credit: see CREDITS.md.
const MUSIC_CREDIT: String = "Music made with Suno"
## A pale wash over the street, so that the menu stands clear of it.
const WASH: Color = Color(0.83, 0.92, 0.97, 0.3)

var _cards: Dictionary = {}
var _heroes: Dictionary = {}
var _keys: KeyCaps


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

	var logo: TextureRect = TextureRect.new()
	logo.texture = load("res://assets/sprites/logo.svg")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(500.0, 344.0)
	var note: Control = UiKit.tilted(
		UiKit.sticky("Either will do. Neither has done this before.", "the Agency", 250.0), -3.0
	)
	note.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var left: VBoxContainer = UiKit.column(18)
	left.add_child(logo)
	left.add_child(note)

	var picks: HBoxContainer = UiKit.row(22)
	for build: String in BUILDS:
		picks.add_child(_card(build))
	var choose_keys: HBoxContainer = UiKit.row(8)
	var choosing: HBoxContainer = UiKit.row(8)
	choosing.add_child(_keys.cap(&"move_left", 28.0))
	choosing.add_child(_keys.cap(&"move_right", 28.0))
	choosing.add_child(UiKit.label("Choose", 15))
	var choose_pill: PanelContainer = UiKit.pill(choosing)
	choose_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	choose_keys.add_child(choose_pill)
	var gap: Control = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choose_keys.add_child(gap)
	choose_keys.add_child(_keys.cap(&"interact", 38.0))
	var go: Button = UiKit.button("Clock in")
	go.pressed.connect(start)
	choose_keys.add_child(go)
	var right: VBoxContainer = UiKit.column(18)
	var heading: PanelContainer = UiKit.pill(UiKit.label("Pick your temp", 30, UiKit.display(700)))
	(heading.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_left = 20.0
	heading.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	right.add_child(heading)
	right.add_child(picks)
	right.add_child(choose_keys)
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var both: HBoxContainer = UiKit.row(64)
	both.add_child(left)
	both.add_child(right)
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.add_child(both)
	add_child(centre)

	var screen_keys: HBoxContainer = UiKit.row(8)
	screen_keys.add_child(_keys.cap(&"fullscreen", 24.0))
	screen_keys.add_child(UiKit.label("Full screen", 13))
	var corner: PanelContainer = UiKit.pill(screen_keys)
	var foot_gap: Control = Control.new()
	foot_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var quit_keys: HBoxContainer = UiKit.row(8)
	quit_keys.add_child(_keys.cap(&"quit", 24.0))
	quit_keys.add_child(UiKit.label("Quit", 13))
	var way_out: PanelContainer = UiKit.pill(quit_keys)
	way_out.mouse_filter = Control.MOUSE_FILTER_STOP
	way_out.gui_input.connect(
		func(event: InputEvent) -> void:
			var click: InputEventMouseButton = event as InputEventMouseButton
			if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
				quit_game()
	)
	var credit_keys: HBoxContainer = UiKit.row(8)
	credit_keys.add_child(_keys.cap(&"credits", 24.0))
	credit_keys.add_child(UiKit.label("Credits", 13))
	var who: PanelContainer = UiKit.pill(credit_keys)
	who.mouse_filter = Control.MOUSE_FILTER_STOP
	who.gui_input.connect(
		func(event: InputEvent) -> void:
			var click: InputEventMouseButton = event as InputEventMouseButton
			if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
				show_credits()
	)
	var foot: HBoxContainer = UiKit.row(14)
	foot.add_child(corner)
	foot.add_child(who)
	foot.add_child(way_out)
	foot.add_child(foot_gap)
	var credit: PanelContainer = UiKit.pill(
		UiKit.label("%s  ·  %s" % [MUSIC_CREDIT, version()], 13)
	)
	(credit.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_left = 20.0
	foot.add_child(credit)
	foot.size_flags_vertical = Control.SIZE_SHRINK_END
	var frame: MarginContainer = UiKit.margin(foot, 22, 22, 22, 22)
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(frame)
	choose(Session.build)
	var asked: String = shift_asked(OS.get_cmdline_user_args())
	if asked == "":
		asked = screen_asked(OS.get_cmdline_user_args())
	if asked != "":
		get_tree().change_scene_to_file.call_deferred(asked)


## The shift that `--shift=N` among `args` asks for, as its scene, or "".
static func shift_asked(args: PackedStringArray) -> String:
	for arg: String in args:
		if arg.begins_with("--shift="):
			var number: int = arg.trim_prefix("--shift=").to_int()
			if number >= 1 and number <= Shift.ORDER.size():
				return Shift.ORDER[number - 1]
	return ""


## The screen that `--screen=rota` or `--screen=credits` among `args` asks
## for, as its scene, or "".
static func screen_asked(args: PackedStringArray) -> String:
	if args.has("--screen=rota"):
		return ROTA
	if args.has("--screen=credits"):
		return CREDITS
	return ""


## The game's version as shown to the player: "v0.1.0". It is set in the
## project file, and the builds are named after it.
static func version() -> String:
	return "v%s" % ProjectSettings.get_setting("application/config/version", "0")


## Picks "man" or "woman": marks the card and makes that hero wave.
func choose(build: String) -> void:
	if not BUILDS.has(build):
		return
	if Session.build != build:
		Sfx.play(&"ui_move")
	Session.build = build
	for other: String in BUILDS:
		var colour: Color = UiKit.YELLOW if other == build else UiKit.WHITE
		var style: StyleBoxFlat = UiKit.style(colour, 20)
		style.set_content_margin_all(12.0)
		(_cards[other] as PanelContainer).add_theme_stylebox_override("panel", style)
	_wave(_heroes[build])


## Goes on to the rota with the hero that is picked.
func start() -> void:
	Sfx.play(&"ui_select")
	started.emit()
	# Only when this is the scene being played, not a part of something else (a test).
	if get_tree().current_scene == self:
		get_tree().change_scene_to_file(ROTA)


## Goes to the credits.
func show_credits() -> void:
	Sfx.play(&"ui_select")
	credits_asked.emit()
	if get_tree().current_scene == self:
		get_tree().change_scene_to_file(CREDITS)


## Leaves the game.
func quit_game() -> void:
	quit_asked.emit()
	# Only when this is the scene being played, not a part of something else (a test).
	if get_tree().current_scene == self:
		get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"quit"):
		quit_game()
	elif event.is_action_pressed(&"credits"):
		show_credits()
	elif event.is_action_pressed(&"move_left"):
		choose(BUILDS[0])
	elif event.is_action_pressed(&"move_right"):
		choose(BUILDS[1])
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"jump"):
		start()


func _wave(hero: Hero) -> void:
	# A hero that has only just been made is not standing on the floor yet.
	if not hero.is_on_floor():
		await get_tree().create_timer(0.4).timeout
	if is_instance_valid(hero) and hero.build == Session.build:
		hero.emote(&"Wave", &"Happy")


## One temp to pick: a live picture of the hero and a name.
func _card(build: String) -> Control:
	var stage: SubViewport = SubViewport.new()
	stage.size = PHOTO
	stage.own_world_3d = true
	stage.msaa_3d = Viewport.MSAA_4X
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var environment: WorldEnvironment = WorldEnvironment.new()
	environment.environment = ToonLook.environment()
	stage.add_child(environment)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, 28.0, 0.0)
	ToonLook.light(sun)
	stage.add_child(sun)
	var floor_body: StaticBody3D = StaticBody3D.new()
	var floor_shape: CollisionShape3D = CollisionShape3D.new()
	floor_shape.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(floor_shape)
	stage.add_child(floor_body)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 30.0
	camera.position = Vector3(0.0, 0.8, 3.1)
	stage.add_child(camera)
	var hero: Hero = (load("res://actors/hero.tscn") as PackedScene).instantiate()
	hero.build = build
	hero.autopilot = func() -> Dictionary: return Hero.STILL
	stage.add_child(hero)
	camera.look_at_from_position(camera.position, Vector3(0.0, 0.66, 0.0))
	_heroes[build] = hero

	var photo: TextureRect = TextureRect.new()
	photo.texture = stage.get_texture()
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.custom_minimum_size = Vector2(PHOTO) / 2.0
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame_style: StyleBoxFlat = UiKit.style(UiKit.SKY, 4, 3, Vector2.ZERO)
	var frame: PanelContainer = UiKit.panel(photo, frame_style)
	var name_tag: Label = UiKit.label(NAMES[build], 20, UiKit.display())
	name_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var inside: VBoxContainer = UiKit.column(6)
	inside.add_child(frame)
	inside.add_child(name_tag)
	var card: PanelContainer = UiKit.panel(inside, UiKit.style())
	card.add_child(stage)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.gui_input.connect(
		func(event: InputEvent) -> void:
			var click: InputEventMouseButton = event as InputEventMouseButton
			if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
				choose(build)
	)
	_cards[build] = card
	return card
