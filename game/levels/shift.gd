class_name Shift
extends Node3D
## What every shift (a mission level) does: sets up the look, the HUD and the
## mission, restarts on R, writes the shift into `Progress` when its last job
## is ticked, and goes back to the rota when the player clocks off. A level's
## own script extends this, wires its parts together and holds its SOLUTION:
## the Autopilot steps that solve it, which its test plays.
##
## A shift scene needs these nodes: WorldEnvironment, Sun, Hero, Tracker, Hud.
## `-- --demo` plays the solution instead of reading the keyboard,
## `-- --no-card` starts without the job sheet, and `-- --no-hud` hides the
## whole HUD: both for screenshots. So are `-- --paused`, which starts with
## the pause menu up, and `-- --hint`, which starts with a hint on the note.
##
## The first time a shift is entered it opens with its job sheet; starting it
## again with R goes straight to work.

## The shifts in the order they are played: three at Clever Clogs AI, then
## Placebo Works, then Upwards Space Agency. The rota (`Rota`) shows them, and
## `Progress` keeps which are finished. Run from the editor, as `make run`
## does, keys 1 to 5 jump straight to one; a build has no such keys, because
## there the shifts open one at a time.
const ORDER: Array[String] = [
	"res://levels/server_room.tscn",
	"res://levels/parcel.tscn",
	"res://levels/working_late.tscn",
	"res://levels/airlock.tscn",
	"res://levels/dish.tscn",
]
## How long the job sheet stays up in a demo before the solution starts.
const DEMO_CARD_SECONDS: float = 3.0
## A machine starting: how far the camera draws back, and for how long.
const START_PULL: float = 2.6
const START_HOLD: float = 1.6
## How much brighter the room flashes as the machine comes on.
const START_FLASH: float = 1.4
## How long after a machine fails to start the temp shrugs: the handle's own
## animation has to finish first.
const SHRUG_AFTER: float = 0.75
## Where a shift is left for: the week's rota.
const ROTA: String = "res://ui/rota.tscn"

var _done: bool = false
var _menu: PauseMenu

@onready var _hero: Hero = $Hero
@onready var _start: Vector3 = $Hero.position


func _ready() -> void:
	Controls.ensure()
	$WorldEnvironment.environment = ToonLook.environment()
	ToonLook.light($Sun)
	if _hero.build != Session.build:
		_hero.set_build(Session.build)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var with_card: bool = Session.briefed != scene_file_path
	if args.has("--no-hud") or args.has("--no-card"):
		with_card = false
	Session.briefed = scene_file_path
	$Hud.bind(_hero, $Tracker, with_card)
	$Tracker.completed.connect(_on_completed)
	for machine: Node in find_children("*", "Machine", true, false):
		(machine as Machine).state_changed.connect(_on_machine_changed)
		(machine as Machine).sputtered.connect(_on_machine_sputtered)
	_menu = PauseMenu.new()
	_menu.chosen.connect(_on_menu_chosen)
	add_child(_menu)
	if args.has("--no-hud"):
		$Hud.hide()
	if args.has("--paused"):
		# Once the camera has found the hero: it stands still with everything else.
		get_tree().create_timer(0.8).timeout.connect(_menu.open)
	if args.has("--hint"):
		$Hud.give_hint.call_deferred()
	if args.has("--demo"):
		var steps: Array[Array] = []
		steps.assign(get("SOLUTION"))
		if with_card:
			steps.push_front(["wait", DEMO_CARD_SECONDS])
			get_tree().create_timer(DEMO_CARD_SECONDS).timeout.connect($Hud.close_card)
		Autopilot.steer(_hero, steps)


func _process(_delta: float) -> void:
	if _hero.position.y < -5.0:
		_hero.position = _start
		_hero.velocity = Vector3.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"reset"):
		get_tree().reload_current_scene()
	elif event.is_action_pressed(&"swap_hero"):
		Session.build = "woman" if _hero.build == "man" else "man"
		_hero.set_build(Session.build)
	elif event.is_action_pressed(&"next_shift") and _done:
		get_tree().change_scene_to_file(ROTA)
	elif OS.has_feature("editor") and event is InputEventKey and event.pressed and not event.echo:
		var number: int = (event as InputEventKey).physical_keycode - KEY_1
		if number >= 0 and number < ORDER.size():
			get_tree().change_scene_to_file(ORDER[number])


## What the pause menu was closed with.
func _on_menu_chosen(what: StringName) -> void:
	# Only when this is the scene being played, not a part of something else (a test).
	if get_tree().current_scene != self:
		return
	match what:
		&"start_again", &"looks":
			# A change of looks shows when the room is loaded again.
			get_tree().reload_current_scene()
		&"rota":
			get_tree().change_scene_to_file(ROTA)
		&"quit":
			get_tree().quit()


## The moment the level is for: the machine runs. The camera draws back to
## show it, the room flashes brighter, and the temp is pleased.
func _on_machine_changed(on: bool) -> void:
	if not on:
		return
	var camera: FollowCamera = get_node_or_null("FollowCamera") as FollowCamera
	if camera:
		camera.pull_back(START_PULL, START_HOLD)
		camera.shake(Machine.START_SECONDS)
	var sun: DirectionalLight3D = $Sun
	var usual: float = sun.light_energy
	var flash: Tween = create_tween()
	flash.tween_property(sun, "light_energy", usual * START_FLASH, 0.25)
	flash.tween_property(sun, "light_energy", usual, 0.9)
	_hero.face.show_expression(&"Happy")
	_hero.bubble(&"exclaim")


## A wrong move: the machine coughed. The temp shrugs it off.
func _on_machine_sputtered() -> void:
	await get_tree().create_timer(SHRUG_AFTER).timeout
	_hero.emote(&"Shrug", &"Puzzled")


func _on_completed() -> void:
	_done = true
	Progress.finish(scene_file_path)
	await get_tree().create_timer(0.4).timeout
	_hero.emote(&"Celebrate", &"Happy")
	Fx.sparks(_hero, Vector3(0.0, 1.5, 0.0), Color.WHITE, 16, 1.3)
