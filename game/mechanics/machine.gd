class_name Machine
extends Powered
## A machine that runs while all its inputs are on: here, a server rack. Each
## light on the front shows one input, so the player can see how many are missing.

const DEAD: Color = Color("5b6478")
const WAITING: Color = Color("f7c948")
const RUNNING: Color = Color("3fb96b")

@export var size: Vector3 = Vector3(2.4, 2.0, 0.8)

var _lights: Array[StandardMaterial3D] = []
var _blink: float = 0.0


func _ready() -> void:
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
	var light: StandardMaterial3D = Greybox.material(DEAD)
	var x: float = -size.x * 0.34 + _lights.size() * 0.3
	add_child(
		Greybox.box(Vector3(0.16, 0.16, 0.06), DEAD, Vector3(x, 1.61, size.z / 2.0 + 0.03), light)
	)
	_lights.append(light)


func set_input(source: Node, on: bool) -> void:
	super(source, on)
	_show()


func _process(delta: float) -> void:
	# A running rack flickers its lights; anything else holds them steady.
	if not is_on():
		return
	_blink += delta
	for index: int in _lights.size():
		var dim: bool = int(_blink * 6.0 + index * 1.7) % 5 == 0
		_lights[index].albedo_color = RUNNING.darkened(0.35) if dim else RUNNING


func _show() -> void:
	var states: Array = _inputs.values()
	for index: int in mini(_lights.size(), states.size()):
		_lights[index].albedo_color = WAITING if states[index] else DEAD
