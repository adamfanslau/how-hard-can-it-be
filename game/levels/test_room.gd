extends Node3D
## Pipeline test room. Shows a character playing its clips while the camera
## swings slowly, so screenshots and clips have something to look at.

@export var clip_order: PackedStringArray = ["Idle", "Shrug", "Idle", "Wave"]
@export var swing_degrees: float = 22.0
@export var swing_seconds: float = 8.0

var _elapsed: float = 0.0
var _clip_index: int = -1

@onready var _pivot: Node3D = $CameraPivot
@onready var _player: AnimationPlayer = _find_player($Hero)


func _ready() -> void:
	$CameraPivot/Camera3D.look_at(_pivot.global_position)
	if _player:
		_player.animation_finished.connect(_on_animation_finished)
		_play_next()


func _process(delta: float) -> void:
	_elapsed += delta
	var phase: float = sin(_elapsed / swing_seconds * TAU)
	_pivot.rotation_degrees.y = phase * swing_degrees


func _play_next() -> void:
	_clip_index = (_clip_index + 1) % clip_order.size()
	var clip: String = clip_order[_clip_index]
	if _player.has_animation(clip):
		_player.play(clip, 0.25)


func _on_animation_finished(_clip: StringName) -> void:
	_play_next()


func _find_player(node: Node) -> AnimationPlayer:
	for child: Node in node.get_children():
		if child is AnimationPlayer:
			return child
		var found: AnimationPlayer = _find_player(child)
		if found:
			return found
	return null
