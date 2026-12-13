class_name Arrival
extends Node3D
## How a shift starts: the agency's van drops the temp in the street outside
## Clever Clogs AI and is gone before they have turned round. Nothing to play:
## it runs by itself for a few seconds and goes on to the first shift. Any
## key skips it.

## The scene is over, played through or skipped.
signal finished

const STREET: PackedScene = preload("res://assets/models/env/street.glb")
const GROUND: Vector3 = Vector3(40.0, 0.2, 12.0)
const NEXT: String = "res://levels/server_room.tscn"
## The keys that skip the scene.
const SKIP: Array[StringName] = [&"interact", &"jump", &"reset", &"ui_cancel"]

## How far along the road the van starts, and how far it drives off, in metres.
const VAN_FROM: float = -17.0
const VAN_TO: float = 24.0
## Where the temp lands on the pavement, beside the van's door.
const DROP: Vector3 = Vector3(-4.3, 0.45, 2.55)
## In front of the sign that says where temps go, and the way round the back.
const SIGN: Vector2 = Vector2(1.9, 2.3)
const SIGN_BOARD: Vector3 = Vector3(2.6, 0.5, 1.5)
const ROUND_THE_BACK: Vector2 = Vector2(9.5, 1.7)
## The camera's two ends: it drifts from one to the other as the scene plays.
## It starts wide, with the company's name in view, and ends close to the door.
const CAMERA_FROM: Vector3 = Vector3(-2.6, 5.2, 18.5)
const CAMERA_TO: Vector3 = Vector3(1.6, 3.0, 10.6)
const AIM_FROM: Vector3 = Vector3(-0.8, 3.1, 0.0)
const AIM_TO: Vector3 = Vector3(-0.6, 1.1, 0.6)
const LENGTH: float = 9.8

var _van: Node3D
var _leaving: bool = false
## How far through its drift the camera is, from 0 to 1.
var _drift: float = 0.0

@onready var _hero: Hero = $Hero
@onready var _camera: Camera3D = $Camera
@onready var _curtain: ColorRect = $Screen/Curtain


func _ready() -> void:
	Controls.ensure()
	$WorldEnvironment.environment = ToonLook.environment()
	ToonLook.light($Sun)
	var street: Node3D = STREET.instantiate()
	add_child(street)
	ToonLook.apply(street, ToonLook.OUTLINE_PROP)
	add_child(Kit.blocker(GROUND, Vector3(0.0, -GROUND.y / 2.0, 1.0)))
	_van = street.find_child("prop_van", true, false)
	if _hero.build != Session.build:
		_hero.set_build(Session.build)
	# The temp is in the van until it stops.
	_hero.hide()
	_hero.set_physics_process(false)
	_hero.position = DROP
	_van.position.x = VAN_FROM
	_camera.position = CAMERA_FROM
	_camera.look_at(AIM_FROM)
	_skip_hint()
	_play()


func _process(_delta: float) -> void:
	_camera.position = CAMERA_FROM.lerp(CAMERA_TO, _drift)
	var aim: Vector3 = AIM_FROM.lerp(AIM_TO, _drift)
	if _hero.visible:
		aim = aim.lerp(_hero.position + Vector3.UP * 0.6, 0.35 * _drift)
	_camera.look_at(aim)


func _unhandled_input(event: InputEvent) -> void:
	for action: StringName in SKIP:
		if event.is_action_pressed(action):
			leave()
			return


## On to the first shift, at once.
func leave() -> void:
	if _leaving:
		return
	_leaving = true
	finished.emit()
	# Only when this is the scene being played, not a part of something else (a test).
	if get_tree().current_scene == self:
		get_tree().change_scene_to_file(NEXT)


## The whole scene, as one timeline.
func _play() -> void:
	var drift: Tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	drift.tween_property(self, "_drift", 1.0, LENGTH * 0.6)
	var line: Tween = create_tween()
	# The van pulls up, braking late.
	line.tween_interval(0.5)
	line.tween_callback(Sfx.play.bind(&"van_in"))
	line.tween_property(_van, "position:x", 0.0, 1.7).set_trans(Tween.TRANS_CUBIC).set_ease(
		Tween.EASE_OUT
	)
	line.tween_property(_van, "rotation:z", deg_to_rad(-1.6), 0.09)
	line.tween_property(_van, "rotation:z", 0.0, 0.22)
	# Out comes the temp, not entirely by choice.
	line.tween_callback(_drop_off)
	line.tween_interval(0.55)
	# And the van is gone.
	line.tween_callback(Sfx.play.bind(&"van_out"))
	line.tween_callback(_watch_it_go)
	line.tween_property(_van, "position:x", VAN_TO, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(
		Tween.EASE_IN
	)
	line.tween_callback(_shrug)
	line.tween_interval(1.4)
	line.tween_callback(_walk_to.bind(SIGN))
	line.tween_interval(2.7)
	line.tween_callback(_read_the_sign)
	line.tween_interval(1.0)
	line.tween_callback(_walk_to.bind(ROUND_THE_BACK))
	line.tween_interval(0.9)
	line.tween_property(_curtain, "color:a", 1.0, 0.45)
	line.tween_callback(leave)


func _drop_off() -> void:
	_hero.rotation.y = PI  # facing the buildings, back to the road
	_hero.show()
	_hero.set_physics_process(true)
	_hero.face.show_expression(&"Oops")
	_hero.bubble(&"oops", 0.9)


func _watch_it_go() -> void:
	_hero.look_towards(_hero.position + Vector3(6.0, 0.0, 1.5))
	_hero.face.show_expression(&"Surprised")


func _shrug() -> void:
	_hero.emote(&"Shrug", &"Worried")


func _walk_to(place: Vector2) -> void:
	_hero.face.show_expression(HeroFace.NEUTRAL)
	Autopilot.steer(_hero, [["goto", place]] as Array[Array])


func _read_the_sign() -> void:
	_hero.look_towards(SIGN_BOARD)
	_hero.face.show_expression(&"Puzzled")
	_hero.bubble(&"question", 0.8)


func _skip_hint() -> void:
	var keys: KeyCaps = KeyCaps.new()
	add_child(keys)
	var words: HBoxContainer = UiKit.row(8)
	words.add_child(keys.cap(&"interact", 24.0))
	words.add_child(UiKit.label("Skip", 13))
	var pill: PanelContainer = UiKit.pill(words)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pill.size_flags_vertical = Control.SIZE_SHRINK_END
	var frame: MarginContainer = UiKit.margin(pill, 22, 22, 22, 22)
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Screen.add_child(frame)
