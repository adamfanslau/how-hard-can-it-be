extends SceneTree
## Photographs the dish with its gears off, hung wrongly, jammed and hung
## rightly, from a camera that sees the dish and the gearbox together.
##   godot --path game -s res://dev/dish_gears.gd -- <output prefix> --no-card --no-hud
##
## It names none of the game's classes: a tool script is compiled before the
## autoloads exist, and a class it named would fail at the first `Sfx`.

const EYE: Vector3 = Vector3(-1.5, 5.2, 5.5)
const LOOKS_AT: Vector3 = Vector3(2.6, 3.3, -3.1)


func _initialize() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var level: Node = (load("res://levels/dish.tscn") as PackedScene).instantiate()
	root.add_child(level)
	await create_timer(1.0).timeout
	var eye: Camera3D = Camera3D.new()
	level.add_child(eye)
	eye.fov = 50.0
	eye.look_at_from_position(EYE, LOOKS_AT)
	eye.make_current()
	var dish: Node = level.get_node("Dish")
	for wire: String in ["WireDishFuse", "WireStart", "WireBrake"]:
		dish.call("set_input", level.get_node(wire), true)
	var board: Node = level.get_node("GearBoard")
	await create_timer(6.0).timeout
	await _shot(out + "_rest.png")
	board.call("peg", 0).call("hang", level.get_node("GearA"))
	board.call("peg", 1).call("hang", level.get_node("GearB"))
	board.call("rework")
	await create_timer(2.5).timeout
	await _shot(out + "_down.png")
	board.call("peg", 2).call("hang", level.get_node("GearBig"))
	board.call("rework")
	await create_timer(1.0).timeout
	await _shot(out + "_jam.png")
	for index: int in 2:
		var peg: Node = board.call("peg", index)
		var gear: Node3D = peg.get("gear")
		gear.reparent(level)
		gear.global_position = Vector3(-1.3 + index * 0.6, 0.0, -1.4)
		gear.rotation = Vector3.ZERO
		peg.set("gear", null)
	board.call("rework")
	await create_timer(2.5).timeout
	await _shot(out + "_up.png")
	quit(0)


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("[shot] %s" % path)
