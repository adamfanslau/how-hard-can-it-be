extends SceneTree
## Plays a level's SOLUTION headless and prints where the hero is twice a second.
##   godot --headless --path game -s res://dev/trace_run.gd -- <scene> [seconds]
##
## It names none of the game's classes, and loads the autopilot when it runs:
## a tool script is compiled before the autoloads exist, and a class it named
## would be compiled with it and fail at the first `Sfx`.


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var level: Node3D = (load(args[0]) as PackedScene).instantiate()
	root.add_child(level)
	var hero: Node3D = level.get_node("Hero")
	var steps: Array[Array] = []
	steps.assign(level.get("SOLUTION"))
	var autopilot: GDScript = load("res://actors/autopilot.gd")
	var pilot: Node = autopilot.call("steer", hero, steps)
	var limit: float = float(args[1]) if args.size() > 1 else 100.0
	var elapsed: float = 0.0
	autopilot.call("fast_forward", 8.0)
	while elapsed < limit and not pilot.call("is_finished"):
		await create_timer(0.5).timeout
		elapsed += 0.5
		var crate: Node3D = level.get_node_or_null("Crate")
		if crate == null:
			crate = level.get_node_or_null("Parcel")
		var lift: Node = level.get_node_or_null("Lift")
		if lift:
			print(
				(
					"       lift on=%s inputs=%s height=%.2f"
					% [lift.call("is_on"), lift.call("inputs_on"), lift.call("height")]
				)
			)
		var index: int = pilot.get("_index")
		print(
			(
				"%5.1fs step %2d %-8s hero (%.2f, %.2f, %.2f) floor=%s wall=%s clip=%s crate (%.2f, %.2f, %.2f)"
				% [
					elapsed,
					index,
					steps[mini(index, steps.size() - 1)][0],
					hero.position.x,
					hero.position.y,
					hero.position.z,
					hero.call("is_on_floor"),
					hero.call("is_on_wall"),
					hero.call("current_clip"),
					crate.position.x if crate else 0.0,
					crate.position.y if crate else 0.0,
					crate.position.z if crate else 0.0,
				]
			)
		)
	print("finished=%s" % pilot.call("is_finished"))
	quit(0)
