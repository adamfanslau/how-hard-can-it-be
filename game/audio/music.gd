extends Node
## Loaded with the game (an autoload): plays the background music. The tracks
## take turns: one plays to its end, then the next, and round again.
## A track whose file is missing is skipped, so the game runs without music.

const TRACKS: Array[String] = [
	"res://assets/audio/music/level_up_1.mp3",
	"res://assets/audio/music/level_up_2.mp3",
]

var _player: AudioStreamPlayer
var _playing: int = -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Sfx.ensure_buses()
	if Sfx.silent_run():
		return
	_player = AudioStreamPlayer.new()
	_player.bus = Sfx.MUSIC_BUS
	_player.finished.connect(_play_next)
	add_child(_player)
	_play_next()


## The number of the track that is playing, counted from 0, or -1 for none.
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


func _play_next() -> void:
	var there: Array[bool] = []
	for path: String in TRACKS:
		there.append(ResourceLoader.exists(path))
	_playing = following(_playing, there)
	if _playing < 0:
		return
	var stream: AudioStream = load(TRACKS[_playing])
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = false  # so that `finished` comes and the next takes over
	_player.stream = stream
	_player.play()
