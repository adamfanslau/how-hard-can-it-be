class_name Machine
extends Powered
## A machine that runs while all its inputs are on: a server rack, a dish. Each
## light on the front shows one input, so the player can see how many are missing.

const DEAD: Color = Color("5b6478")
const WAITING: Color = Color("f7c948")
const RUNNING: Color = Color("3fb96b")
## How fast a running machine's turning piece goes round, in radians a second.
const SPIN: float = 0.9
## How long the starting-up sound runs before the steady hum takes over, in seconds.
const START_SECONDS: float = 2.2

@export var size: Vector3 = Vector3(2.4, 2.0, 0.8)
## The model that stands for the machine: "rack" or "dish" (both drawn at the
## default size), or empty for a plain block.
@export var model: StringName = &""

var _art: Node3D
## The piece of the model that turns while the machine runs, if it has one.
var _spinner: Node3D

var _lights: Array[StandardMaterial3D] = []
var _blink: float = 0.0
var _hum: AudioStreamPlayer
var _hum_fade: Tween


func _ready() -> void:
	_hum = Sfx.loop(&"machine_hum", self)
	if model != &"":
		add_child(Kit.blocker(size, Vector3(0.0, size.y / 2.0, 0.0)))
		_art = Kit.model(model)
		add_child(_art)
		_spinner = Kit.piece(_art, "spin")
		_hide_spare_lights.call_deferred()
		_show.call_deferred()
		return
	add_child(Greybox.solid(size, Color("2e3445"), Vector3(0.0, size.y / 2.0, 0.0)))
	for row: int in 4:
		var y: float = 0.35 + row * 0.42
		add_child(
			Greybox.box(
				Vector3(size.x * 0.84, 0.28, 0.04), Color("d9dce1"), Vector3(0, y, size.z / 2.0)
			)
		)
	_show.call_deferred()


func add_input(source: Node) -> void:
	super(source)
	if _art:
		_lights.append(Kit.lamp(_art, "light_%d" % _lights.size(), DEAD))
		return
	var light: StandardMaterial3D = Greybox.material(DEAD)
	var x: float = -size.x * 0.34 + _lights.size() * 0.3
	add_child(
		Greybox.box(Vector3(0.16, 0.16, 0.06), DEAD, Vector3(x, 1.61, size.z / 2.0 + 0.03), light)
	)
	_lights.append(light)


func set_input(source: Node, on: bool) -> void:
	super(source, on)
	_show()


func _power_changed(now_on: bool) -> void:
	var was_on: bool = is_on()
	super(now_on)
	if is_on() == was_on:
		return
	if _hum_fade:
		_hum_fade.kill()
	if not is_on():
		_hum.stop()
		Sfx.play(&"machine_stop")
		return
	# The start-up sound first; the hum comes up underneath as it ends.
	Sfx.play(&"machine_start")
	_hum.volume_db = -40.0
	_hum_fade = create_tween()
	_hum_fade.tween_interval(START_SECONDS)
	_hum_fade.tween_callback(_hum.play)
	_hum_fade.tween_property(_hum, "volume_db", 0.0, 0.5)


func _process(delta: float) -> void:
	# A running rack flickers its lights; anything else holds them steady.
	if not is_on():
		return
	_blink += delta
	if _spinner:
		_spinner.rotate_y(delta * SPIN)
	for index: int in _lights.size():
		var dim: bool = int(_blink * 6.0 + index * 1.7) % 5 == 0
		_lights[index].albedo_color = RUNNING.darkened(0.35) if dim else RUNNING


## A model has more lights than most machines have inputs.
func _hide_spare_lights() -> void:
	var index: int = _lights.size()
	while Kit.piece(_art, "light_%d" % index):
		Kit.piece(_art, "light_%d" % index).hide()
		index += 1


func _show() -> void:
	var states: Array = _inputs.values()
	for index: int in mini(_lights.size(), states.size()):
		_lights[index].albedo_color = WAITING if states[index] else DEAD
