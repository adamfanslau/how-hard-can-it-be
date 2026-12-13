extends Node
## Loaded with the game (an autoload): plays the sound effects. A part asks
## for a sound by name, `Sfx.play(&"lever_on")`, and knows nothing more.
## The sounds are made by `art/audio/build_sounds.py`; `SOUNDS` lists them.
##
## A scene that has just loaded is silent for a moment: parts settle into
## their starting states then (a fuse box that starts filled), and that is
## not something the player did.

const FILES: String = "res://assets/audio/sfx/%s.wav"
const SOUNDS: Array[StringName] = [
	&"step_1",
	&"step_2",
	&"step_3",
	&"jump",
	&"land",
	&"pick_up",
	&"put_down",
	&"fuse_in",
	&"fuse_out",
	&"lever_on",
	&"lever_off",
	&"pedal_down",
	&"pedal_up",
	&"button",
	&"door_open",
	&"door_close",
	&"lift",
	&"machine_start",
	&"machine_hum",
	&"machine_stop",
	&"scrape",
	&"van_in",
	&"van_out",
	&"ui_move",
	&"ui_select",
	&"card_in",
	&"card_out",
	&"tick",
	&"complete",
	&"fizz",
	&"bubble",
]
## The sounds that run for as long as something lasts: see `loop`.
const LOOPS: Array[StringName] = [&"machine_hum", &"scrape"]
const BUS: StringName = &"Sfx"
const MUSIC_BUS: StringName = &"Music"
## The music sits under the effects: it is mastered loud.
const MUSIC_DB: float = -10.0
## How long a new scene stays silent, in seconds.
const SETTLE: float = 0.4
## How many sounds can play at once before the oldest is cut off.
const VOICES: int = 12

var _streams: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _scene: Node
var _scene_age: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ensure_buses()
	for index: int in VOICES:
		var voice: AudioStreamPlayer = AudioStreamPlayer.new()
		voice.bus = BUS
		add_child(voice)
		_voices.append(voice)


## Counts how long the scene on screen has been there. It is counted here and
## not when a sound is asked for, or a scene's first sound would start the
## clock and never be heard.
func _process(delta: float) -> void:
	var scene: Node = get_tree().current_scene
	if scene != _scene:
		_scene = scene
		_scene_age = 0.0
	else:
		_scene_age += delta


## Plays a sound once. `spread` varies its pitch a little each time, so that
## a sound heard often (a footstep) does not sound like a machine.
func play(sound: StringName, volume_db: float = 0.0, spread: float = 0.0) -> void:
	if _settling():
		return
	var stream: AudioStream = stream_for(sound)
	if stream == null:
		return
	var voice: AudioStreamPlayer = _voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	voice.stream = stream
	voice.volume_db = volume_db
	voice.pitch_scale = 1.0 + randf_range(-spread, spread)
	voice.play()


## A player for one of the `LOOPS`, added to `owner_node` and not yet playing.
## The caller starts and stops it; it goes when its owner goes.
func loop(sound: StringName, owner_node: Node) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = stream_for(sound)
	player.bus = BUS
	owner_node.add_child(player)
	return player


## The stream for a sound, or null (with an error) if there is none by that name.
func stream_for(sound: StringName) -> AudioStream:
	if _streams.has(sound):
		return _streams[sound]
	if not SOUNDS.has(sound):
		push_error("Sfx: no sound called '%s'" % sound)
		return null
	var stream: AudioStreamWAV = load(FILES % sound)
	if LOOPS.has(sound):
		stream = stream.duplicate()
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		# In samples, not bytes: the importer may have compressed the data.
		stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	_streams[sound] = stream
	return stream


## Makes the two buses the game mixes on, if they are not there yet.
func ensure_buses() -> void:
	for bus: StringName in [BUS, MUSIC_BUS]:
		if AudioServer.get_bus_index(bus) >= 0:
			continue
		AudioServer.add_bus()
		var index: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus)
		AudioServer.set_bus_send(index, &"Master")
		if bus == MUSIC_BUS:
			AudioServer.set_bus_volume_db(index, MUSIC_DB)


## True when nobody is listening: no display, a tool script (screenshots),
## or `-- --mute` on the command line.
func silent_run() -> bool:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().has("--mute"):
		return true
	for arg: String in OS.get_cmdline_args():
		if arg == "-s" or arg == "--script":
			return true
	return false


func _settling() -> bool:
	var scene: Node = get_tree().current_scene
	return scene == null or scene != _scene or _scene_age < SETTLE
