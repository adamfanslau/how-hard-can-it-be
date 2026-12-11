extends SceneTree
## Photographs every expression of both heroes in the game's look.
##   godot --path game --resolution 480x480 -s res://dev/face_shots.gd -- <output folder>
## Writes <folder>/<man|woman>_<Expression>.png.

const TOON_LOOK: GDScript = preload("res://look/toon_look.gd")
const HERO_FACE: GDScript = preload("res://actors/hero_face.gd")
const HEROES: Dictionary = {
	"man": "res://assets/models/characters/hero_man.glb",
	"woman": "res://assets/models/characters/hero_woman.glb",
}
const SHOWN: Array[StringName] = [
	&"Neutral", &"Happy", &"Surprised", &"Puzzled", &"Worried", &"Determined", &"Oops", &"Blink"
]


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("usage: -s res://dev/face_shots.gd -- <output folder>")
		quit(1)
		return
	var folder: String = args[0]
	DirAccess.make_dir_recursive_absolute(folder)

	var stage: Node3D = Node3D.new()
	root.add_child(stage)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = TOON_LOOK.environment()
	stage.add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38.0, 32.0, 0.0)
	stage.add_child(sun)
	TOON_LOOK.light(sun)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 30.0
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0.34, 1.0, 1.5), Vector3(0.0, 0.94, 0.0))

	for hero_name: String in HEROES:
		var hero: Node3D = (load(HEROES[hero_name]) as PackedScene).instantiate()
		stage.add_child(hero)
		TOON_LOOK.apply(hero, TOON_LOOK.OUTLINE_HERO)
		_arms_down(hero)
		var face: HeroFace = HERO_FACE.new()
		face.blinks = false
		hero.add_child(face)
		for shape: StringName in SHOWN:
			face.show_expression(&"Neutral", 0.0)
			face.set_weight(&"Blink", 0.0)
			if shape == &"Blink":
				face.set_weight(&"Blink", 1.0)
			else:
				face.show_expression(shape, 0.0)
			await create_timer(0.15).timeout
			await RenderingServer.frame_post_draw
			var path: String = "%s/%s_%s.png" % [folder, hero_name, shape]
			if root.get_texture().get_image().save_png(path) != OK:
				push_error("cannot save %s" % path)
				quit(1)
				return
		hero.queue_free()
		await process_frame
	print("[faces] %d shots -> %s" % [HEROES.size() * SHOWN.size(), folder])
	quit(0)


## The models rest in a T-pose; hold the first frame of Idle so the arms hang.
func _arms_down(hero: Node) -> void:
	var players: Array[Node] = hero.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return
	var player: AnimationPlayer = players[0]
	if player.has_animation("Idle"):
		player.play("Idle")
		player.seek(0.0, true)
		player.pause()
