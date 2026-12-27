extends Node3D
## A camera flight round one room or scene, for the review board: over it, in
## through the open side, along the machines and out towards the door. The
## hero stands where the shift starts and nothing is played.
##   -- --room=res://levels/server_room.tscn   the level to fly round
##   -- --at=8                                 hold the camera at that second
## The level reads its own arguments too: pass --no-hud, and --tidy if wanted.

const DEFAULT_ROOM: String = "res://levels/server_room.tscn"
## One flight per scene, by the scene's file name. Each point is
## [second, where the camera is, what it looks at].
const PATHS: Dictionary = {
	"server_room":
	[
		[0.0, Vector3(-3.0, 7.0, 10.5), Vector3(0.0, 0.6, -0.4)],
		[5.0, Vector3(4.5, 5.6, 9.0), Vector3(0.3, 0.8, -0.6)],
		[9.0, Vector3(2.6, 2.3, 2.9), Vector3(-3.6, 0.7, 1.9)],
		[13.0, Vector3(-0.9, 1.8, 2.0), Vector3(-2.8, 1.0, -3.2)],
		[17.0, Vector3(-0.4, 1.7, 0.9), Vector3(1.4, 1.2, -3.4)],
		[21.0, Vector3(0.8, 1.7, 0.3), Vector3(4.2, 1.0, -1.6)],
		[25.0, Vector3(1.2, 1.7, 1.6), Vector3(4.6, 1.0, 2.0)],
		[28.0, Vector3(1.6, 1.7, 1.8), Vector3(4.6, 1.0, 2.0)],
	],
	"airlock":
	[
		[0.0, Vector3(-4.0, 7.0, 9.5), Vector3(0.0, 0.6, -0.3)],
		[5.0, Vector3(4.5, 5.6, 8.0), Vector3(0.3, 0.8, -0.5)],
		[9.0, Vector3(-1.2, 2.2, 2.6), Vector3(-4.6, 1.0, -0.6)],
		[13.0, Vector3(-1.9, 1.9, 0.9), Vector3(0.2, 1.0, -3.0)],
		[16.0, Vector3(0.5, 2.6, -1.7), Vector3(3.4, 1.0, -2.2)],
		[19.0, Vector3(2.2, 1.8, 1.0), Vector3(3.2, 1.3, -3.0)],
		[23.0, Vector3(2.0, 1.8, 0.4), Vector3(4.9, 1.0, -1.5)],
		[26.0, Vector3(1.7, 1.8, 1.5), Vector3(4.9, 1.2, 0.6)],
		[28.0, Vector3(1.6, 1.8, 1.7), Vector3(4.9, 1.2, 0.8)],
	],
	"dish":
	[
		[0.0, Vector3(-4.5, 8.5, 11.5), Vector3(0.3, 1.0, -0.5)],
		[5.0, Vector3(5.5, 7.5, 10.0), Vector3(0.8, 1.2, -0.8)],
		[9.0, Vector3(-0.5, 2.4, 2.8), Vector3(-5.0, 1.2, 0.0)],
		[13.0, Vector3(-2.0, 2.2, 1.6), Vector3(-3.0, 1.8, -3.4)],
		[17.0, Vector3(0.2, 3.6, 1.8), Vector3(3.6, 2.4, -2.6)],
		[21.0, Vector3(1.0, 5.4, 2.6), Vector3(4.3, 4.8, -3.1)],
		[25.0, Vector3(2.4, 2.0, 3.0), Vector3(5.3, 1.0, 2.0)],
		[28.0, Vector3(2.6, 1.9, 2.9), Vector3(5.3, 1.0, 2.0)],
	],
	"parcel":
	[
		[0.0, Vector3(-3.0, 7.6, 9.6), Vector3(0.2, 0.2, 0.4)],
		[5.0, Vector3(4.5, 6.4, 9.0), Vector3(0.5, 0.4, 0.0)],
		[9.0, Vector3(-2.2, 2.3, 2.6), Vector3(-5.8, 0.9, -0.9)],
		[13.0, Vector3(-3.6, 1.9, 1.6), Vector3(-2.2, 0.8, -3.0)],
		[17.0, Vector3(0.6, 2.0, 1.6), Vector3(1.6, 1.1, -3.4)],
		[21.0, Vector3(2.2, 2.0, 0.8), Vector3(4.8, 1.1, -3.0)],
		[25.0, Vector3(3.0, 1.9, 1.0), Vector3(6.3, 1.0, 2.0)],
		[28.0, Vector3(3.3, 1.8, 1.2), Vector3(6.3, 1.0, 2.2)],
	],
	"working_late":
	[
		[0.0, Vector3(-3.0, 7.6, 9.6), Vector3(0.2, 0.2, 0.4)],
		[5.0, Vector3(4.5, 6.4, 9.0), Vector3(0.5, 0.4, 0.0)],
		[9.0, Vector3(-2.4, 2.2, 2.4), Vector3(-5.6, 1.0, -1.0)],
		[13.0, Vector3(-3.4, 2.0, 1.9), Vector3(-4.0, 1.5, -3.4)],
		[17.0, Vector3(0.9, 2.1, 2.6), Vector3(1.2, 1.5, -3.4)],
		[21.0, Vector3(2.6, 1.9, 0.6), Vector3(5.6, 1.1, -3.0)],
		[25.0, Vector3(3.0, 1.9, 0.6), Vector3(6.3, 1.0, 2.2)],
		[28.0, Vector3(3.3, 1.8, 0.8), Vector3(6.3, 1.0, 2.4)],
	],
	"outside":
	[
		[0.0, Vector3(-12.0, 7.0, 12.0), Vector3(-2.0, 2.0, 0.0)],
		[6.0, Vector3(-7.5, 2.2, 8.5), Vector3(-4.5, 1.0, 3.6)],
		[11.0, Vector3(-1.5, 1.9, 5.2), Vector3(0.0, 2.6, -1.0)],
		[16.0, Vector3(3.2, 2.0, 4.6), Vector3(3.6, 0.8, 0.4)],
		[21.0, Vector3(9.0, 4.2, 9.5), Vector3(0.5, 3.0, -1.0)],
		[26.0, Vector3(0.0, 6.5, 15.5), Vector3(0.0, 2.8, -1.0)],
		[28.0, Vector3(0.0, 6.6, 16.0), Vector3(0.0, 2.8, -1.0)],
	],
}

var _path: Array = []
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
	_path = PATHS[room.get_file().get_basename()]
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
	var last: int = _path.size() - 1
	var index: int = 0
	while index < last - 1 and _time >= _path[index + 1][0]:
		index += 1
	var span: float = _path[index + 1][0] - _path[index][0]
	var along: float = clampf((_time - _path[index][0]) / span, 0.0, 1.0)
	var where: Vector3 = _between(1, index, along)
	_camera.look_at_from_position(where, _between(2, index, along))


## A smooth curve through column `column` of the path, `along` of the way from
## point `index` to the next.
func _between(column: int, index: int, along: float) -> Vector3:
	var last: int = _path.size() - 1
	var before: Vector3 = _path[maxi(index - 1, 0)][column]
	var after: Vector3 = _path[mini(index + 2, last)][column]
	var from: Vector3 = _path[index][column]
	var to: Vector3 = _path[index + 1][column]
	return from.cubic_interpolate(to, before, after, along)
