extends Node3D
## Reference room for the game's look: the AI startup's server room with both
## heroes acting out a few clips and expressions. `make look-shots` captures it
## for the review board. Add `-- --close` for a camera near the heroes' faces.

## What each hero does, in order: [clip, expression].
const MAN_ACTS: Array[Array] = [
	["Shrug", &"Puzzled"], ["Idle", &"Neutral"], ["Idle", &"Determined"]
]
const WOMAN_ACTS: Array[Array] = [["Idle", &"Neutral"], ["Wave", &"Happy"], ["Idle", &"Surprised"]]

@export var swing_degrees: float = 9.0
@export var swing_seconds: float = 8.0

var _elapsed: float = 0.0

@onready var _pivot: Node3D = $CameraPivot
@onready var _camera: Camera3D = $CameraPivot/Camera3D


func _ready() -> void:
	if OS.get_cmdline_user_args().has("--close"):
		_pivot.position = Vector3(0.5, 0.93, -1.3)
		_camera.position = Vector3(0.25, 0.2, 2.75)
		_camera.fov = 30.0
		swing_degrees = 5.0
	_camera.look_at(_pivot.global_position)
	$HeroMan.rotation_degrees.y = -14.0
	$HeroWoman.rotation_degrees.y = 20.0

	$WorldEnvironment.environment = ToonLook.environment()
	ToonLook.light($Sun)
	ToonLook.apply($Room, ToonLook.OUTLINE_PROP)
	for hero: Node3D in [$HeroMan, $HeroWoman]:
		ToonLook.apply(hero, ToonLook.OUTLINE_HERO)
	_perform($HeroMan, MAN_ACTS)
	_perform($HeroWoman, WOMAN_ACTS)


func _process(delta: float) -> void:
	_elapsed += delta
	_pivot.rotation_degrees.y = sin(_elapsed / swing_seconds * TAU) * swing_degrees


func _perform(hero: Node3D, acts: Array[Array]) -> void:
	var players: Array[Node] = hero.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return
	var face: HeroFace = HeroFace.new()
	hero.add_child(face)
	var show: Dictionary = {"player": players[0], "face": face, "acts": acts, "index": -1}
	show.player.animation_finished.connect(_next_act.bind(show).unbind(1))
	_next_act(show)


func _next_act(show: Dictionary) -> void:
	show.index = (show.index + 1) % show.acts.size()
	var act: Array = show.acts[show.index]
	show.player.play(act[0], 0.25)
	show.face.show_expression(act[1], 0.18)
