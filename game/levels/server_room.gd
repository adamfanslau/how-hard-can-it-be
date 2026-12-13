extends Node3D
## Shift 1: the server room. Greybox. The design is docs/puzzles/server-room.md.
## The parts are wired together by the Wire nodes in the scene; this script
## only starts things up and handles restarting.
##
## `-- --demo` plays the solution instead of reading the keyboard.

## The solution from the design page, as Autopilot steps. The test plays it.
const SOLUTION: Array[Array] = [
	["wait", 0.6],
	# Push the crate west, then north, to stand beside the storage platform.
	["goto", Vector2(3.5, 2.55)],
	["goto", Vector2(3.5, 1.8), true],
	["goto", Vector2(-2.0, 1.8), false, false],
	["goto", Vector2(-2.0, 2.75)],
	["goto", Vector2(-2.66, 2.75), true],
	["goto", Vector2(-2.66, 0.0), false, false],
	# Up onto the crate, up onto the platform, take the fuse.
	["goto", Vector2(-2.66, -0.7)],
	["goto", Vector2(-2.66, -1.9), true],
	["use"],
	# Down, and put the fuse in the fuse box.
	["goto", Vector2(-1.2, -1.9)],
	["goto", Vector2(-0.8, -2.7), true],
	["use"],
	# Pull the breaker.
	["goto", Vector2(3.6, -2.3)],
	["goto", Vector2(3.6, -2.75), true],
	["use"],
	# Push the crate east, then south onto the cooling pedal.
	["goto", Vector2(-4.0, 0.3)],
	["goto", Vector2(-4.0, -0.64), true],
	["goto", Vector2(2.5, -0.64), false, false],
	["goto", Vector2(2.5, -1.7)],
	["goto", Vector2(3.15, -1.7), true],
	["goto", Vector2(3.15, -0.25), false, false],
	# Out of the door.
	["goto", Vector2(4.05, -0.25)],
	["goto", Vector2(4.05, 2.0)],
	["goto", Vector2(5.9, 2.0)],
	["wait", 3.0],
]

@onready var _hero: Hero = $Hero
@onready var _start: Vector3 = $Hero.position


func _ready() -> void:
	Controls.ensure()
	$WorldEnvironment.environment = ToonLook.environment()
	ToonLook.light($Sun)
	$CrateButton.pressed.connect($Crate.reset)
	$Hud.bind(_hero, $Tracker)
	$Tracker.completed.connect(_on_completed)
	if OS.get_cmdline_user_args().has("--demo"):
		Autopilot.steer(_hero, SOLUTION)


func _process(_delta: float) -> void:
	if _hero.position.y < -5.0:
		_hero.position = _start
		_hero.velocity = Vector3.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"reset"):
		get_tree().reload_current_scene()
	elif event.is_action_pressed(&"swap_hero"):
		_hero.set_build("woman" if _hero.build == "man" else "man")


func _on_completed() -> void:
	await get_tree().create_timer(0.4).timeout
	_hero.emote(&"Celebrate", &"Happy")
