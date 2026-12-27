class_name Fan
extends Powered
## A fan on the end of a pipe: it runs while its pipe brings it air. The lamp
## on top says so, and the hand of its dial swings over from low to high.
## Its front is +z.

const SIZE: Vector3 = Vector3(0.5, 0.7, 0.4)
const HIGH: Color = Color("4da3e8")
const LOW: Color = Color("5b6478")
## Radians a second at full speed, and how fast it gets there.
const SPEED: float = 14.0
const SPIN_UP: float = 12.0
## Where the blades and the dial's hand turn, as art/blender/lib/parts.py draws them.
const HUB: Vector3 = Vector3(0.0, 0.36, 0.27)
const DIAL: Vector3 = Vector3(0.11, 0.8, 0.1)
## How far the hand leans from upright, to the left while the fan stands still.
const SWING: float = 1.1

var _blades: Node3D
var _hand: Node3D
var _lamp: StandardMaterial3D
var _speed: float = 0.0
var _whirr: AudioStreamPlayer


func _ready() -> void:
	add_child(Kit.blocker(SIZE, Vector3(0.0, SIZE.y / 2.0, 0.0)))
	var model: Node3D = Kit.model("fan")
	add_child(model)
	_blades = Kit.pivot(model, ["spin"], HUB)
	_hand = Kit.pivot(model, ["needle"], DIAL)
	_hand.rotation.z = SWING
	_lamp = Kit.lamp(model, "lamp", LOW)
	_whirr = Sfx.loop(&"fan_run", self)


func _power_changed(now_on: bool) -> void:
	_set_on(now_on)
	Kit.shine(_lamp, HIGH if now_on else LOW)
	_whirr.playing = now_on


func _process(delta: float) -> void:
	_speed = move_toward(_speed, SPEED if is_on() else 0.0, SPIN_UP * delta)
	_blades.rotation.z += _speed * delta
	_hand.rotation.z = lerpf(SWING, -SWING, _speed / SPEED)
