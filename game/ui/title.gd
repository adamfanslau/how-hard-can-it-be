class_name Title
extends Control
## The first screen: the logo and the choice between the two temps, with the
## street outside the first workplace behind them. The pick is kept in
## `Session.build`, where every shift reads it.
##
## `-- --shift=2` on the command line goes straight on to that shift. It is
## for checking a finished build, which cannot be told which scene to open.

## The player asked to leave the game.
signal quit_asked

const BUILDS: Array[String] = ["man", "woman"]
const NAMES: Dictionary = {"man": "Him", "woman": "Her"}
## The heroes are drawn at twice the size they are shown, to stay sharp.
const PHOTO: Vector2i = Vector2i(400, 520)
## Where "Clock in" leads: the arrival in the street, which goes on to the first shift.
const ARRIVAL: String = "res://levels/arrival.tscn"
## The music is used on terms that ask for this credit: see CREDITS.md.
const MUSIC_CREDIT: String = "Music made with Suno"
const STREET: PackedScene = preload("res://assets/models/env/street.glb")
## The camera behind the menu drifts along the street between these two, to
## and fro, looking at the same spot.
const CAMERA_FROM: Vector3 = Vector3(-4.0, 3.4, 18.5)
const CAMERA_TO: Vector3 = Vector3(4.0, 3.4, 18.5)
const AIM: Vector3 = Vector3(0.0, 1.7, 0.0)
## A pale wash over the street, so that the menu stands clear of it.
const WASH: Color = Color(0.83, 0.92, 0.97, 0.3)
const DRIFT_SECONDS: float = 26.0
## How wide the model's road is, a little short so that copies overlap.
const ROAD_WIDTH: float = 6.9

var _cards: Dictionary = {}
var _heroes: Dictionary = {}
var _keys: KeyCaps
var _camera: Camera3D
## How far along its drift the camera is, from 0 to 1.
var _drift: float = 0.0


func _ready() -> void:
	Controls.ensure()
	_keys = KeyCaps.new()
	add_child(_keys)
	_backdrop()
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
	var foot: HBoxContainer = UiKit.row(14)
	foot.add_child(corner)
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
	if asked != "":
		get_tree().change_scene_to_file.call_deferred(asked)


func _process(_delta: float) -> void:
	_camera.look_at_from_position(CAMERA_FROM.lerp(CAMERA_TO, _drift), AIM)


## The street, seen from across the road, before the van has come.
func _backdrop() -> void:
	var world: Node3D = Node3D.new()
	add_child(world)
	var environment: WorldEnvironment = WorldEnvironment.new()
	environment.environment = ToonLook.environment()
	world.add_child(environment)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 50.0
	ToonLook.light(sun)
	world.add_child(sun)
	var street: Node3D = STREET.instantiate()
	world.add_child(street)
	ToonLook.apply(street, ToonLook.OUTLINE_PROP)
	var van: Node3D = street.find_child("prop_van", true, false)
	if van:
		van.hide()
	# The camera stands in the road and sees past its near edge: more road.
	var road: Node3D = street.find_child("shell_road", true, false)
	for lane: int in [1, 2] if road else []:
		var more: Node3D = road.duplicate()
		more.position.z += ROAD_WIDTH * lane
		road.get_parent().add_child(more)
	_camera = Camera3D.new()
	_camera.fov = 36.0
	world.add_child(_camera)
	_camera.make_current()
	var drift: Tween = create_tween().set_loops()
	drift.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	drift.tween_property(self, "_drift", 1.0, DRIFT_SECONDS)
	drift.tween_property(self, "_drift", 0.0, DRIFT_SECONDS)


## The shift that `--shift=N` among `args` asks for, as its scene, or "".
static func shift_asked(args: PackedStringArray) -> String:
	for arg: String in args:
		if arg.begins_with("--shift="):
			var number: int = arg.trim_prefix("--shift=").to_int()
			if number >= 1 and number <= Shift.ORDER.size():
				return Shift.ORDER[number - 1]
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


## Goes on to the arrival, and so the first shift, with the hero that is picked.
func start() -> void:
	Sfx.play(&"ui_select")
	get_tree().change_scene_to_file(ARRIVAL)


## Leaves the game.
func quit_game() -> void:
	quit_asked.emit()
	# Only when this is the scene being played, not a part of something else (a test).
	if get_tree().current_scene == self:
		get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"quit"):
		quit_game()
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
