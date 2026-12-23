extends Node
## Loaded with the game (an autoload): plays the background music. The tracks
## take turns, and round again. A track is not played to its last moment: the
## tracks stop dead there, so the next one comes in under it over `BLEND`
## seconds while it fades away. A track whose file is missing is skipped, so
## the game runs without music.

const TRACKS: Array[String] = [
	"res://assets/audio/music/level_up_1.mp3",
	"res://assets/audio/music/level_up_2.mp3",
]
## How long one track takes to hand over to the next, in seconds.
const BLEND: float = 4.0
## A player this quiet is as good as silent.
const SILENT_DB: float = -60.0

## The two players: one for the track that is playing and one for the track
## that is coming in.
var _players: Array[AudioStreamPlayer] = []
var _front: int = 0
var _playing: int = -1
## How far the handover has got, 0 to 1, or -1 when there is none.
var _blend: float = -1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Sfx.ensure_buses()
	if Sfx.silent_run():
		set_process(false)
		return
	for index: int in 2:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = Sfx.MUSIC_BUS
		player.finished.connect(_on_finished.bind(index))
		add_child(player)
		_players.append(player)
	_start_next(_players[_front])
	# For checking a handover without waiting a minute for it:
	# `-- --music-at=50` starts the first track that many seconds in.
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("--music-at=") and _players[_front].playing:
			_players[_front].seek(word.trim_prefix("--music-at=").to_float())


## The number of the track that is playing, counted from 0, or -1 for none.
## During a handover it is the one coming in.
func playing() -> int:
	return _playing


## Which track follows track `current`, given which of them exist. -1 if none
## does. With every track there, they simply take turns.
static func following(current: int, there: Array[bool]) -> int:
	for step: int in range(1, there.size() + 1):
		var candidate: int = (current + step) % there.size()
		if there[candidate]:
			return candidate
	return -1


## How loud the track going out (x) and the one coming in (y) are when a
## handover is `done`, 0 to 1, as a share of full volume. Together they stay
## about as loud as one track, so the music neither dips nor swells on the
## way, and the one going out is all but gone well before it stops.
static func blend_levels(done: float) -> Vector2:
	var angle: float = clampf(done, 0.0, 1.0) * PI / 2.0
	return Vector2(cos(angle) * cos(angle), sin(angle))


## True when a track of this length that has got to `position` should start
## handing over. A track too short to blend twice over is played to its end.
static func is_time_to_blend(position: float, length: float) -> bool:
	return length > BLEND * 2.0 and position >= length - BLEND


func _process(delta: float) -> void:
	if _players.is_empty():
		return
	var front: AudioStreamPlayer = _players[_front]
	var back: AudioStreamPlayer = _players[1 - _front]
	if _blend < 0.0:
		if (
			front.playing
			and is_time_to_blend(front.get_playback_position(), front.stream.get_length())
		):
			_blend = 0.0
			back.volume_db = SILENT_DB
			_start_next(back)
		return
	_blend += delta / BLEND
	var levels: Vector2 = blend_levels(_blend)
	front.volume_db = maxf(linear_to_db(levels.x), SILENT_DB)
	back.volume_db = maxf(linear_to_db(levels.y), SILENT_DB)
	if _blend >= 1.0:
		_finish_blend()


## The track that was going out has run out, or the handover is complete.
func _finish_blend() -> void:
	_players[_front].stop()
	_front = 1 - _front
	_players[_front].volume_db = 0.0
	_blend = -1.0


func _on_finished(index: int) -> void:
	if index != _front:
		return
	if _blend >= 0.0:
		# It ran out a moment before the handover was complete.
		_finish_blend()
	else:
		# No handover happened (a very short track): simply go on.
		_players[_front].volume_db = 0.0
		_start_next(_players[_front])


func _start_next(player: AudioStreamPlayer) -> void:
	var there: Array[bool] = []
	for path: String in TRACKS:
		there.append(ResourceLoader.exists(path))
	_playing = following(_playing, there)
	if _playing < 0:
		return
	var stream: AudioStream = load(TRACKS[_playing])
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = false  # so that it ends and the next takes over
	player.stream = stream
	player.play()
