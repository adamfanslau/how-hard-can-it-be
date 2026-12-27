class_name Controls
extends RefCounted
## The game's input actions, registered in code so that they are all in one
## readable place. Call `ensure()` before reading input.

const KEYS: Dictionary = {
	&"move_left": [KEY_A, KEY_LEFT],
	&"move_right": [KEY_D, KEY_RIGHT],
	&"move_forward": [KEY_W, KEY_UP],
	&"move_back": [KEY_S, KEY_DOWN],
	&"jump": [KEY_SPACE],
	&"walk": [KEY_SHIFT],
	&"interact": [KEY_F, KEY_ENTER],
	&"camera_left": [KEY_Q],
	&"camera_right": [KEY_E],
	&"swap_hero": [KEY_TAB],
	&"reset": [KEY_R],
	&"briefing": [KEY_B],
	&"next_shift": [KEY_N],
	&"credits": [KEY_C],
	&"fullscreen": [KEY_Z, KEY_F11],
	&"pause": [KEY_ESCAPE, KEY_P],
	&"quit": [KEY_ESCAPE],
}
## Keys whose full name is too long for a key cap.
const SHORT: Dictionary = {KEY_ESCAPE: "Esc"}
## Gamepad: left stick moves, right stick turns the camera.
const STICK: Dictionary = {
	&"move_left": [JOY_AXIS_LEFT_X, -1.0],
	&"move_right": [JOY_AXIS_LEFT_X, 1.0],
	&"move_forward": [JOY_AXIS_LEFT_Y, -1.0],
	&"move_back": [JOY_AXIS_LEFT_Y, 1.0],
	&"camera_left": [JOY_AXIS_RIGHT_X, -1.0],
	&"camera_right": [JOY_AXIS_RIGHT_X, 1.0],
}
const BUTTONS: Dictionary = {
	&"jump": JOY_BUTTON_A,
	&"walk": JOY_BUTTON_B,
	&"interact": JOY_BUTTON_X,
	&"swap_hero": JOY_BUTTON_Y,
	&"reset": JOY_BUTTON_BACK,
	&"briefing": JOY_BUTTON_LEFT_SHOULDER,
	&"next_shift": JOY_BUTTON_RIGHT_SHOULDER,
	&"credits": JOY_BUTTON_Y,
	&"pause": JOY_BUTTON_START,
	&"quit": JOY_BUTTON_BACK,
}
## What is printed on a gamepad button, for prompts on screen.
const BUTTON_NAMES: Dictionary = {
	JOY_BUTTON_A: "A",
	JOY_BUTTON_B: "B",
	JOY_BUTTON_X: "X",
	JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "Back",
	JOY_BUTTON_START: "Start",
	JOY_BUTTON_LEFT_SHOULDER: "LB",
	JOY_BUTTON_RIGHT_SHOULDER: "RB",
}


static func ensure() -> void:
	for action: StringName in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.3)
		for key: Key in KEYS[action]:
			var event: InputEventKey = InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
		if STICK.has(action):
			var motion: InputEventJoypadMotion = InputEventJoypadMotion.new()
			motion.axis = STICK[action][0]
			motion.axis_value = STICK[action][1]
			InputMap.action_add_event(action, motion)
		if BUTTONS.has(action):
			var button: InputEventJoypadButton = InputEventJoypadButton.new()
			button.button_index = BUTTONS[action]
			InputMap.action_add_event(action, button)


## What to print on a key cap for `action`: the key, or the gamepad button
## when `pad` is set and the action has one.
static func glyph(action: StringName, pad: bool = false) -> String:
	if pad and BUTTONS.has(action):
		return BUTTON_NAMES.get(BUTTONS[action], "?")
	if not KEYS.has(action):
		return "?"
	var key: Key = KEYS[action][0]
	return SHORT.get(key, OS.get_keycode_string(key))
