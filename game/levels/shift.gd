class_name Shift
extends Node3D
## What every shift (a mission level) does: sets up the look, the HUD and the
## mission, restarts on R, and moves on to the next shift when this one is
## done. A level's own script extends this, wires its parts together and holds
## its SOLUTION: the Autopilot steps that solve it, which its test plays.
##
## A shift scene needs these nodes: WorldEnvironment, Sun, Hero, Tracker, Hud.
## `-- --demo` plays the solution instead of reading the keyboard, and
## `-- --no-hud` hides the HUD, for screenshots that UI mock-ups are drawn over.

## The shifts in the order they are played. Keys 1, 2, 3 jump straight to one.
const ORDER: Array[String] = [
	"res://levels/server_room.tscn",
	"res://levels/airlock.tscn",
	"res://levels/dish.tscn",
]

var _done: bool = false

@onready var _hero: Hero = $Hero
@onready var _start: Vector3 = $Hero.position


func _ready() -> void:
	Controls.ensure()
	$WorldEnvironment.environment = ToonLook.environment()
	ToonLook.light($Sun)
	$Hud.bind(_hero, $Tracker, _next() != "")
	$Tracker.completed.connect(_on_completed)
	if OS.get_cmdline_user_args().has("--no-hud"):
		$Hud.hide()
	if OS.get_cmdline_user_args().has("--demo"):
		var steps: Array[Array] = []
		steps.assign(get("SOLUTION"))
		Autopilot.steer(_hero, steps)


func _process(_delta: float) -> void:
	if _hero.position.y < -5.0:
		_hero.position = _start
		_hero.velocity = Vector3.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"reset"):
		get_tree().reload_current_scene()
	elif event.is_action_pressed(&"swap_hero"):
		_hero.set_build("woman" if _hero.build == "man" else "man")
	elif event.is_action_pressed(&"next_shift") and _done and _next() != "":
		get_tree().change_scene_to_file(_next())
	elif event is InputEventKey and event.pressed and not event.echo:
		var number: int = (event as InputEventKey).physical_keycode - KEY_1
		if number >= 0 and number < ORDER.size():
			get_tree().change_scene_to_file(ORDER[number])


## The scene that follows this one, or "" after the last.
func _next() -> String:
	var index: int = ORDER.find(scene_file_path)
	return ORDER[index + 1] if index >= 0 and index + 1 < ORDER.size() else ""


func _on_completed() -> void:
	_done = true
	await get_tree().create_timer(0.4).timeout
	_hero.emote(&"Celebrate", &"Happy")
