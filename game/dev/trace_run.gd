extends SceneTree
## Plays a level's SOLUTION headless and prints where the hero is twice a second.
##   godot --headless --path game -s res://dev/trace_run.gd -- <scene> [seconds]


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var level: Node3D = (load(args[0]) as PackedScene).instantiate()
	root.add_child(level)
	var hero: Hero = level.get_node("Hero")
	var steps: Array[Array] = []
	steps.assign(level.get("SOLUTION"))
	var pilot: Autopilot = Autopilot.steer(hero, steps)
	var limit: float = float(args[1]) if args.size() > 1 else 70.0
	var elapsed: float = 0.0
	Autopilot.fast_forward(8.0)
	while elapsed < limit and not pilot.is_finished():
		await create_timer(0.5).timeout
		elapsed += 0.5
		var crate: Node3D = level.get_node_or_null("Crate")
		var lift: Lift = level.get_node_or_null("Lift")
		if lift:
			print(
				(
					"       lift on=%s inputs=%s height=%.2f"
					% [lift.is_on(), lift.inputs_on(), lift.height()]
				)
			)
		print(
			(
				"%5.1fs step %2d %-8s hero (%.2f, %.2f, %.2f) floor=%s wall=%s clip=%s crate (%.2f, %.2f, %.2f)"
				% [
					elapsed,
					pilot._index,
					steps[mini(pilot._index, steps.size() - 1)][0],
					hero.position.x,
					hero.position.y,
					hero.position.z,
					hero.is_on_floor(),
					hero.is_on_wall(),
					hero.current_clip(),
					crate.position.x if crate else 0.0,
					crate.position.y if crate else 0.0,
					crate.position.z if crate else 0.0,
				]
			)
		)
	print("finished=%s" % pilot.is_finished())
	quit(0)
