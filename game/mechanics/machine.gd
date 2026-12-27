class_name Machine
extends Powered
## A machine that runs while all its inputs are on: a server rack, a dish. Each
## light on the front shows one input, so the player can see how many are missing.

## It tried to start and could not: a start handle was pulled while something
## else is still missing. The level makes the joke of it.
signal sputtered

const DEAD: Color = Color("5b6478")
const WAITING: Color = Color("f7c948")
const RUNNING: Color = Color("3fb96b")
## How fast a running machine's turning piece goes round, in radians a second.
const SPIN: float = 0.9
## The models whose piece is a fan, not a dish, and so goes faster.
const FAST_SPIN: Dictionary = {&"rack": 11.0}
## How long the turning piece takes to get up to speed, or to stop, in seconds.
const SPIN_UP: float = 1.2
## When, after starting, each light in turn goes green: on the beeps of the
## starting-up sound (art/audio/build_sounds.py).
const LIGHT_UP: Array[float] = [0.25, 0.55, 0.85]
## How long the starting-up sound runs before the steady hum takes over, in seconds.
const START_SECONDS: float = 2.2
## Where a model's `head` is hinged, measured from the machine's foot, and
## how long it takes to tip, in seconds.
const HUB: Vector3 = Vector3(0.0, 3.3, 0.0)
const TIP_SECONDS: float = 1.4
## The colour of the sparks a machine throws when it starts.
const START_SPARKS: Color = Color(0.7, 1.0, 0.85)

@export var size: Vector3 = Vector3(2.4, 2.0, 0.8)
## The model that stands for the machine: "rack" or "dish" (both drawn at the
## default size), or empty for a plain block.
@export var model: StringName = &""

var _art: Node3D
## The piece of the model that turns while the machine runs, if it has one.
var _spinner: Node3D
## The hinge of the model's `head`, if it has one: it turns with the spinner.
var _hinge: Node3D
var _tipping: Tween

var _lights: Array[StandardMaterial3D] = []
## The model's small lights that flicker while it runs, in the richer look.
var _activity: ShaderMaterial
var _spill: OmniLight3D
var _blink: float = 0.0
var _hum: AudioStreamPlayer
var _hum_fade: Tween
var _speed: float = 0.0
## Seconds since it started; the lights come on in a row over the first of them.
var _running: float = 0.0


func _ready() -> void:
	_hum = Sfx.loop(&"machine_hum", self)
	if model != &"":
		add_child(Kit.blocker(size, Vector3(0.0, size.y / 2.0, 0.0)))
		_art = Kit.model(model)
		add_child(_art)
		_spinner = Kit.piece(_art, "spin")
		if _spinner and Kit.piece(_art, "head"):
			_hinge = Kit.pivot(_art, ["head"], HUB)
			_hinge.reparent(_spinner)
		_activity = RoomLife.activity(_art)
		_spill = RoomLife.spill(_art, size)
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
	var was: bool = _inputs.get(source, false)
	super(source, on)
	_show()
	# Somebody pulled the handle and it is not enough: say so.
	if on and not was and not is_powered() and (source_part(source) is Lever):
		sputter()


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
		_show()
		return
	_running = 0.0
	# The start-up sound first; the hum comes up underneath as it ends.
	Sfx.play(&"machine_start")
	if Sfx.settled():
		var top: Vector3 = Vector3(0.0, size.y + 0.05, 0.0)
		Fx.sparks(self, top, START_SPARKS, 18, 1.4)
		Fx.steam(self, top, 6, 0.4)
	_hum.volume_db = -40.0
	_hum_fade = create_tween()
	_hum_fade.tween_interval(START_SECONDS)
	_hum_fade.tween_callback(_hum.play)
	_hum_fade.tween_property(_hum, "volume_db", 0.0, 0.5)


## A cough and a puff of steam: the machine cannot start yet.
func sputter() -> void:
	Sfx.play(&"fizz")
	Fx.steam(self, Vector3(0.0, size.y + 0.1, 0.0))
	sputtered.emit()


## Tips the model's head: so many degrees forward and down from where the
## model has it, or back and up for less than nothing.
func tip(degrees: float) -> void:
	if _hinge == null:
		return
	if _tipping:
		_tipping.kill()
	_tipping = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tipping.tween_property(_hinge, "rotation:x", deg_to_rad(degrees), TIP_SECONDS)


## How far the head is tipped now, in degrees.
func tipped() -> float:
	return rad_to_deg(_hinge.rotation.x) if _hinge else 0.0


## The part a wire carries the signal of, or the source itself.
static func source_part(source: Node) -> Node:
	if source is Wire:
		return (source as Wire).source_node()
	return source


func _process(delta: float) -> void:
	if _spinner:
		var top: float = FAST_SPIN.get(model, SPIN)
		_speed = move_toward(_speed, top if is_on() else 0.0, top / SPIN_UP * delta)
		_spinner.rotate_y(delta * _speed)
	if _activity:
		var busy: float = clampf(_running - LIGHT_UP[-1], 0.0, 1.0) if is_on() else 0.0
		_activity.set_shader_parameter(&"running", busy)
	if _spill:
		var lit: float = clampf(_running / LIGHT_UP[-1], 0.0, 1.0) if is_on() else 0.0
		_spill.light_energy = lerpf(_spill.light_energy, RoomLife.SPILL_ENERGY * lit, 0.1)
	# A running rack flickers its lights; anything else holds them steady.
	if not is_on():
		return
	_blink += delta
	_running += delta
	for index: int in _lights.size():
		# Starting up, the lights go green one after another, on the beeps.
		if _running < LIGHT_UP[mini(index, LIGHT_UP.size() - 1)]:
			continue
		var dim: bool = int(_blink * 6.0 + index * 1.7) % 5 == 0
		Kit.shine(_lights[index], RUNNING.darkened(0.35) if dim else RUNNING)


## A model has more lights than most machines have inputs.
func _hide_spare_lights() -> void:
	var index: int = _lights.size()
	while Kit.piece(_art, "light_%d" % index):
		Kit.piece(_art, "light_%d" % index).hide()
		index += 1


func _show() -> void:
	var states: Array = _inputs.values()
	for index: int in mini(_lights.size(), states.size()):
		Kit.shine(_lights[index], WAITING if states[index] else DEAD)
