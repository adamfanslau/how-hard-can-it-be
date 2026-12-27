class_name Fan
extends Powered
## A fan on the end of a pipe: it runs while its pipe brings it air, and a
## lamp on top says so. Its front is +z. A plain block for now.

const SIZE: Vector3 = Vector3(0.5, 0.7, 0.4)
const BODY: Color = Color("d9dce1")
const BLADE: Color = Color("1b2440")
const HIGH: Color = Color("4da3e8")
const LOW: Color = Color("5b6478")
## Radians a second at full speed, and how fast it gets there.
const SPEED: float = 14.0
const SPIN_UP: float = 12.0

var _blades: Node3D
var _lamp: StandardMaterial3D
var _speed: float = 0.0


func _ready() -> void:
	add_child(Greybox.solid(SIZE, BODY, Vector3(0.0, SIZE.y / 2.0, 0.0)))
	_blades = Node3D.new()
	_blades.position = Vector3(0.0, 0.4, SIZE.z / 2.0 + 0.02)
	_blades.add_child(Greybox.box(Vector3(0.4, 0.08, 0.03), BLADE))
	_blades.add_child(Greybox.box(Vector3(0.08, 0.4, 0.03), BLADE))
	add_child(_blades)
	_lamp = Greybox.material(LOW)
	add_child(Greybox.box(Vector3(0.18, 0.1, 0.18), LOW, Vector3(0.0, SIZE.y + 0.05, 0.0), _lamp))


func _power_changed(now_on: bool) -> void:
	_set_on(now_on)
	Kit.shine(_lamp, HIGH if now_on else LOW)


func _process(delta: float) -> void:
	_speed = move_toward(_speed, SPEED if is_on() else 0.0, SPIN_UP * delta)
	_blades.rotation.z += _speed * delta
