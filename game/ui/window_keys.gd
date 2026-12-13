extends Node
## Loaded with the game (an autoload): puts the game in full screen when it
## starts, and switches between full screen and a window on a key. Captures,
## tests and tools stay in a window: see `_wants_window`.

## How much of the screen's height the window takes when not in full screen.
const WINDOW_SHARE: float = 0.8
const SHAPE: float = 16.0 / 9.0
## Engine arguments that mean a tool script is running, not the game.
const SCRIPT_ARGS: Array[String] = ["-s", "--script"]


func _ready() -> void:
	# The key works in the pause menu too.
	process_mode = Node.PROCESS_MODE_ALWAYS
	Controls.ensure()
	if not _wants_window():
		get_window().mode = Window.MODE_FULLSCREEN
	elif OS.get_cmdline_user_args().has("--windowed"):
		_fit.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"fullscreen"):
		toggle()


func is_fullscreen() -> bool:
	return get_window().mode != Window.MODE_WINDOWED


func toggle() -> void:
	var window: Window = get_window()
	if is_fullscreen():
		window.mode = Window.MODE_WINDOWED
		_fit.call_deferred()
	else:
		window.mode = Window.MODE_FULLSCREEN


## Makes the window a good size for its screen and centres it. A fixed size
## in pixels comes out tiny on a high-density screen.
func _fit() -> void:
	var window: Window = get_window()
	var screen: Rect2i = DisplayServer.screen_get_usable_rect(window.current_screen)
	var height: float = minf(screen.size.y * WINDOW_SHARE, screen.size.x * 0.9 / SHAPE)
	var size: Vector2i = Vector2i(roundi(height * SHAPE), roundi(height))
	window.size = size
	window.position = screen.position + (screen.size - size) / 2


## True when the game should not take over the screen: no display, a tool
## script (screenshots), a recording, or `-- --windowed` on the command line.
## The engine's own `--windowed` flag cannot be seen from here.
func _wants_window() -> bool:
	if DisplayServer.get_name() == "headless" or OS.has_feature("movie"):
		return true
	if OS.get_cmdline_user_args().has("--windowed"):
		return true
	for arg: String in OS.get_cmdline_args():
		if SCRIPT_ARGS.has(arg):
			return true
	return false
