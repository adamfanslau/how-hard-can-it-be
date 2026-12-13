extends Node3D
## A camera flight round one room, for the review board: over it, in through
## the open side, along the machines and out towards the door. The hero stands
## where the shift starts and nothing is played.
##   -- --room=res://levels/server_room.tscn   the level to fly round
##   -- --at=8                                 hold the camera at that second
## The level reads its own arguments too: pass --no-hud, and --tidy if wanted.

const DEFAULT_ROOM: String = "res://levels/server_room.tscn"
## [second, where the camera is, what it looks at]
const PATH: Array[Array] = [
	[0.0, Vector3(-3.0, 7.0, 10.5), Vector3(0.0, 0.6, -0.4)],
	[5.0, Vector3(4.5, 5.6, 9.0), Vector3(0.3, 0.8, -0.6)],
	[9.0, Vector3(2.6, 2.3, 2.9), Vector3(-3.6, 0.7, 1.9)],
	[13.0, Vector3(-0.9, 1.8, 2.0), Vector3(-2.8, 1.0, -3.2)],
	[17.0, Vector3(-0.4, 1.7, 0.9), Vector3(1.4, 1.2, -3.4)],
	[21.0, Vector3(0.8, 1.7, 0.3), Vector3(4.2, 1.0, -1.6)],
	[25.0, Vector3(1.2, 1.7, 1.6), Vector3(4.6, 1.0, 2.0)],
	[28.0, Vector3(1.6, 1.7, 1.8), Vector3(4.6, 1.0, 2.0)],
]

var _camera: Camera3D
var _time: float = 0.0
var _hold: bool = false


func _ready() -> void:
	var room: String = DEFAULT_ROOM
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--room="):
			room = arg.trim_prefix("--room=")
		elif arg.begins_with("--at="):
			_time = float(arg.trim_prefix("--at="))
			_hold = true
	add_child((load(room) as PackedScene).instantiate())
	_camera = Camera3D.new()
	_camera.fov = 50.0
	add_child(_camera)
	_place()


func _process(delta: float) -> void:
	if not _hold:
		_time += delta
	_place()


func _place() -> void:
	_camera.make_current()
	var last: int = PATH.size() - 1
	var index: int = 0
	while index < last - 1 and _time >= PATH[index + 1][0]:
		index += 1
	var span: float = PATH[index + 1][0] - PATH[index][0]
	var along: float = clampf((_time - PATH[index][0]) / span, 0.0, 1.0)
	var where: Vector3 = _between(1, index, along)
	_camera.look_at_from_position(where, _between(2, index, along))


## A smooth curve through column `column` of the path, `along` of the way from
## point `index` to the next.
func _between(column: int, index: int, along: float) -> Vector3:
	var last: int = PATH.size() - 1
	var before: Vector3 = PATH[maxi(index - 1, 0)][column]
	var after: Vector3 = PATH[mini(index + 2, last)][column]
	var from: Vector3 = PATH[index][column]
	var to: Vector3 = PATH[index + 1][column]
	return from.cubic_interpolate(to, before, after, along)
