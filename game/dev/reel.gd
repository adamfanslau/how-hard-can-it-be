extends Node3D
## Both heroes playing every animation clip in turn, with its name on screen.
## Recorded for the review board by `make look-shots`.

const TOON_LOOK: GDScript = preload("res://look/toon_look.gd")
## [clip, expression, seconds]. Zero seconds means "play it once".
const REEL: Array[Array] = [
	[&"Idle", &"Neutral", 2.0],
	[&"Walk", &"Neutral", 2.4],
	[&"Run", &"Determined", 2.4],
	[&"Jump", &"Surprised", 0.0],
	[&"Fall", &"Worried", 1.3],
	[&"Land", &"Neutral", 0.0],
	[&"Push", &"Determined", 2.6],
	[&"Carry", &"Neutral", 2.4],
	[&"PullLever", &"Determined", 0.0],
	[&"PressButton", &"Neutral", 0.0],
	[&"Shrug", &"Puzzled", 0.0],
	[&"Wave", &"Happy", 0.0],
	[&"Celebrate", &"Happy", 0.0],
	[&"Fail", &"Oops", 0.0],
]
const PAUSE: float = 0.3

var _players: Array[AnimationPlayer] = []
var _faces: Array[HeroFace] = []
var _label: Label
var _index: int = -1
var _left: float = 0.0


func _ready() -> void:
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = TOON_LOOK.environment()
	add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	add_child(sun)
	TOON_LOOK.light(sun)

	var ground: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(30.0, 30.0)
	var grey: StandardMaterial3D = StandardMaterial3D.new()
	grey.albedo_color = Color("bcc6d6")
	plane.material = grey
	ground.mesh = plane
	add_child(ground)

	var camera: Camera3D = Camera3D.new()
	camera.fov = 34.0
	add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 0.95, 3.3), Vector3(0.0, 0.7, 0.0))

	for placing: Array in [[Hero.MODELS.man, -0.6], [Hero.MODELS.woman, 0.6]]:
		var hero: Node3D = (load(placing[0]) as PackedScene).instantiate()
		hero.position.x = placing[1]
		hero.rotation_degrees.y = 38.0
		add_child(hero)
		TOON_LOOK.apply(hero, TOON_LOOK.OUTLINE_HERO)
		var player: AnimationPlayer = hero.find_children("*", "AnimationPlayer", true, false)[0]
		for clip: StringName in Hero.LOOPING:
			player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		_players.append(player)
		var face: HeroFace = HeroFace.new()
		hero.add_child(face)
		_faces.append(face)

	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(40.0, 28.0)
	_label.add_theme_font_size_override("font_size", 54)
	_label.add_theme_color_override("font_color", Color("1b2440"))
	layer.add_child(_label)


func _process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	_index = (_index + 1) % REEL.size()
	var act: Array = REEL[_index]
	var length: float = _players[0].get_animation(act[0]).length
	_left = (act[2] if act[2] > 0.0 else length) + PAUSE
	_label.text = act[0]
	for player: AnimationPlayer in _players:
		player.play(act[0], 0.15)
	for face: HeroFace in _faces:
		face.show_expression(act[1])
