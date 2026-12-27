extends SceneTree
## Walks the way a player goes, by pressing the keys: title, rota, the
## arrival, shift 1 (which plays its own solution), Clock off, and the rota
## again with Monday stamped. Checks the scene at every step.
##   godot --path game -s res://dev/week_walk.gd -- --demo --no-card [out.png]
##
## It names none of the game's classes: see trace_run.gd.

const TITLE: String = "res://ui/title.tscn"
const SPEED: float = 6.0

var _failed: bool = false


func _initialize() -> void:
	var progress: GDScript = load("res://ui/progress.gd")
	var autopilot: GDScript = load("res://actors/autopilot.gd")
	change_scene_to_file(TITLE)
	await _expect("title")
	await _press(&"interact")
	await _expect("rota")
	_check(current_scene.call("chosen") == 0, "a fresh week opens on Monday")
	await _press(&"move_right")
	await _press(&"interact")
	await _expect("rota", "Tuesday is not open yet")
	await _press(&"move_left")
	await _press(&"interact")
	await _expect("arrival")
	await _press(&"jump")
	await _expect("server_room")
	autopilot.call("fast_forward", SPEED)
	var waited: float = 0.0
	while waited < 150.0 and not current_scene.get_node("Tracker").call("is_complete"):
		await create_timer(1.0).timeout
		waited += 1.0
	autopilot.call("fast_forward", 1.0)
	_check(current_scene.get_node("Tracker").call("is_complete"), "shift 1 is finished")
	_check(progress.call("count") == 1, "and written into the week")
	await create_timer(1.0).timeout
	await _press(&"next_shift")
	await _expect("rota")
	await create_timer(1.6).timeout
	_check(current_scene.call("chosen") == 1, "the rota opens on Tuesday")
	_check(current_scene.call("card", 0).call("is_stamped"), "and Monday has its stamp")
	for arg: String in OS.get_cmdline_user_args():
		if arg.ends_with(".png"):
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(arg)
	await _press(&"move_left")
	await _press(&"interact")
	await _expect("server_room", "Monday again goes straight to the room")
	print("[walk] %s" % ("FAILED" if _failed else "title > rota > arrival > shift 1 > rota: ok"))
	quit(1 if _failed else 0)


func _press(action: StringName) -> void:
	for down: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await create_timer(0.15).timeout


## Waits for the scene to change and checks which one is on.
func _expect(scene: String, why: String = "") -> void:
	await create_timer(0.7).timeout
	var on: String = (
		current_scene.scene_file_path.get_file().get_basename() if current_scene else ""
	)
	_check(on == scene, "%s is on%s" % [scene, "" if why == "" else " (%s)" % why], on)


func _check(good: bool, what: String, found: String = "") -> void:
	if not good:
		_failed = true
	print("[walk] %s %s%s" % ["ok   " if good else "WRONG", what, "" if good else ": " + found])
