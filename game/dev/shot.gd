extends SceneTree
## Loads a scene, lets it run briefly and saves a screenshot.
##   godot --path game -s res://dev/shot.gd -- <scene> <output.png> [seconds]


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("usage: -s res://dev/shot.gd -- <scene> <output.png> [seconds]")
		quit(1)
		return
	var wait: float = float(args[2]) if args.size() > 2 else 1.0
	var packed: PackedScene = load(args[0])
	if packed == null:
		push_error("cannot load scene %s" % args[0])
		quit(1)
		return
	root.add_child(packed.instantiate())
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var error: Error = image.save_png(args[1])
	if error != OK:
		push_error("cannot save %s" % args[1])
		quit(1)
		return
	print("[shot] %s -> %s" % [args[0], args[1]])
	quit(0)
