extends SceneTree
## Photographs a hero at several moments of every animation clip, to check poses.
##   godot --path game --resolution 300x380 -s res://dev/move_shots.gd -- <folder> [man|woman]
## Writes <folder>/<Clip>_<n>.png.

const TOON_LOOK: GDScript = preload("res://look/toon_look.gd")
const MOMENTS: Array[float] = [0.0, 0.2, 0.4, 0.6, 0.8]


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("usage: -s res://dev/move_shots.gd -- <output folder> [man|woman]")
		quit(1)
		return
	var folder: String = args[0]
	var who: String = args[1] if args.size() > 1 else "man"
	DirAccess.make_dir_recursive_absolute(folder)

	var stage: Node3D = Node3D.new()
	root.add_child(stage)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = TOON_LOOK.environment()
	stage.add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 25.0, 0.0)
	stage.add_child(sun)
	TOON_LOOK.light(sun)
	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(6.0, 6.0)
	var grey: StandardMaterial3D = StandardMaterial3D.new()
	grey.albedo_color = Color("bcc6d6")
	plane.material = grey
	floor_mesh.mesh = plane
	stage.add_child(floor_mesh)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 36.0
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(2.1, 0.85, 1.9), Vector3(0.0, 0.66, 0.0))

	var hero: Node3D = (
		(load("res://assets/models/characters/hero_%s.glb" % who) as PackedScene).instantiate()
	)
	stage.add_child(hero)
	TOON_LOOK.apply(hero, TOON_LOOK.OUTLINE_HERO)
	var player: AnimationPlayer = hero.find_children("*", "AnimationPlayer", true, false)[0]
	for clip: String in player.get_animation_list():
		var length: float = player.get_animation(clip).length
		for index: int in MOMENTS.size():
			player.play(clip)
			player.seek(MOMENTS[index] * length, true)
			player.pause()
			await create_timer(0.08).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%d.png" % [folder, clip, index])
	print("[moves] %d clips -> %s" % [player.get_animation_list().size(), folder])
	quit(0)
