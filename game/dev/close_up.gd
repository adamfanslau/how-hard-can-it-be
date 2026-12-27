extends SceneTree
## Photographs a level from a camera of its own, for a close look at a piece
## of art: where the level's camera would not show it, or not near enough.
##   godot --path game -s res://dev/close_up.gd -- <scene> <output.png> \
##       --eye=x,y,z --at=x,y,z [--after=seconds] [--fov=degrees] [--demo --no-card ...]
## Arguments it does not know are the level's own (`--demo` plays the solution,
## so `--after` then picks a moment of it).
##
## It names none of the game's classes: a tool script is compiled before the
## autoloads exist, and a class it named would fail at the first `Sfx`.


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var eye: Vector3 = Vector3(0.0, 6.0, 8.0)
	var at: Vector3 = Vector3.ZERO
	var after: float = 1.5
	var fov: float = 50.0
	for arg: String in args:
		if arg.begins_with("--eye="):
			eye = _point(arg.trim_prefix("--eye="))
		elif arg.begins_with("--at="):
			at = _point(arg.trim_prefix("--at="))
		elif arg.begins_with("--after="):
			after = float(arg.trim_prefix("--after="))
		elif arg.begins_with("--fov="):
			fov = float(arg.trim_prefix("--fov="))
	var level: Node = (load(args[0]) as PackedScene).instantiate()
	root.add_child(level)
	await create_timer(after).timeout
	var camera: Camera3D = Camera3D.new()
	level.add_child(camera)
	camera.fov = fov
	camera.look_at_from_position(eye, at)
	camera.make_current()
	# A few frames, so that walls which hide from the camera have settled.
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[1])
	print("[shot] %s" % args[1])
	quit(0)


func _point(text: String) -> Vector3:
	var numbers: PackedStringArray = text.split(",")
	return Vector3(float(numbers[0]), float(numbers[1]), float(numbers[2]))
