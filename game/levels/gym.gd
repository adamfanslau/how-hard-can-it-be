extends Node3D
## A plain room for trying the hero's movement: steps to jump up, a gap to jump
## across, and keys for the emotes. Greybox: blocks, no art.
##
## `-- --demo` plays a scripted run instead of reading the keyboard, for the
## review clip.

## Blocks to climb: [centre, size, colour].
const BLOCKS: Array[Array] = [
	[Vector3(2.2, 0.15, 0.0), Vector3(1.3, 0.3, 1.6), "f7c948"],
	[Vector3(3.5, 0.3, 0.0), Vector3(1.3, 0.6, 1.6), "f2705c"],
	[Vector3(4.8, 0.45, 0.0), Vector3(1.3, 0.9, 1.6), "1f9a8e"],
	[Vector3(-2.6, 0.3, -1.6), Vector3(1.5, 0.6, 1.5), "b7aceb"],
	[Vector3(-4.9, 0.3, -1.6), Vector3(1.5, 0.6, 1.5), "b7aceb"],
]
## Number keys and what they play: [clip, expression].
const EMOTES: Dictionary = {
	KEY_1: [&"Shrug", &"Puzzled"],
	KEY_2: [&"Wave", &"Happy"],
	KEY_3: [&"Celebrate", &"Happy"],
	KEY_4: [&"Fail", &"Oops"],
	KEY_5: [&"PullLever", &"Determined"],
	KEY_6: [&"PressButton", &"Neutral"],
}
## The scripted run. Each step is one of:
##   ["wait", seconds]
##   ["goto", place on the floor (x, z), walk?]   jumps by itself when blocked
##   ["jump", seconds to hold the button]
##   ["emote", clip, expression, seconds]
const DEMO: Array[Array] = [
	["wait", 1.0],
	["goto", Vector2(-1.6, 1.2), true],
	["wait", 0.5],
	["goto", Vector2(0.9, 0.0), false],
	["goto", Vector2(4.8, 0.0), false],
	["goto", Vector2(4.8, 0.3), true],
	["emote", &"Celebrate", &"Happy", 2.0],
	["goto", Vector2(4.8, 1.25), true],
	["wait", 0.8],
	["emote", &"Fail", &"Oops", 2.4],
	["goto", Vector2(0.6, 1.4), false],
	["goto", Vector2(0.6, 1.6), true],
	["emote", &"Shrug", &"Puzzled", 1.9],
	["jump", 0.3],
	["wait", 1.2],
	["emote", &"Wave", &"Happy", 2.4],
]
const DEMO_STEP_LIMIT: float = 6.0

var _demo_time: float = 0.0
var _demo_step: int = -1

@onready var _hero: Hero = $Hero
@onready var _start: Vector3 = $Hero.position


func _ready() -> void:
	Controls.ensure()
	$WorldEnvironment.environment = ToonLook.environment()
	ToonLook.light($Sun)
	_add_block("shell_floor", Vector3(0.0, -0.1, 0.0), Vector3(26.0, 0.2, 14.0), Color("bcc6d6"))
	_add_block("shell_wall", Vector3(0.0, 1.5, -4.0), Vector3(26.0, 3.0, 0.2), Color("f4f1ea"))
	_add_block(
		"shell_skirting", Vector3(0.0, 0.5, -3.88), Vector3(26.0, 1.0, 0.06), Color("7fd1c4")
	)
	for index: int in BLOCKS.size():
		var block: Array = BLOCKS[index]
		_add_block("shell_block_%d" % index, block[0], block[1], Color(block[2]))
	if OS.get_cmdline_user_args().has("--demo"):
		_hero.autopilot = _demo_input
		$Hint.hide()


func _process(delta: float) -> void:
	if _hero.autopilot.is_valid():
		_run_demo(delta)
	if _hero.position.y < -5.0:
		_reset()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"reset"):
		_reset()
	elif event.is_action_pressed(&"swap_hero"):
		_hero.set_build("woman" if _hero.build == "man" else "man")
	var key: InputEventKey = event as InputEventKey
	if key and key.pressed and not key.echo and EMOTES.has(key.physical_keycode):
		var act: Array = EMOTES[key.physical_keycode]
		_hero.emote(act[0], act[1])


func _reset() -> void:
	_hero.position = _start
	_hero.velocity = Vector3.ZERO


## A box you can stand on. The name starts with "shell_" so it gets no outline:
## an outline made by growing a sharp-edged box splits at the corners.
func _add_block(block_name: String, centre: Vector3, size: Vector3, colour: Color) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = block_name
	body.position = centre
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = colour
	mesh.material = material
	mesh_instance.mesh = mesh
	body.add_child(mesh_instance)
	add_child(body)
	ToonLook.apply(body)


func _run_demo(delta: float) -> void:
	_demo_time -= delta
	var step: Array = DEMO[maxi(_demo_step, 0)]
	var arrived: bool = step[0] == "goto" and _to_goal(step[1]).length() < 0.12
	if _demo_step >= 0 and _demo_time > 0.0 and not arrived:
		return
	_demo_step = (_demo_step + 1) % DEMO.size()
	step = DEMO[_demo_step]
	match step[0]:
		"goto":
			_demo_time = DEMO_STEP_LIMIT
		"emote":
			_demo_time = step[3]
			_hero.emote(step[1], step[2])
		_:
			_demo_time = step[1]


func _demo_input() -> Dictionary:
	var step: Array = DEMO[maxi(_demo_step, 0)]
	var input: Dictionary = {"move": Vector2.ZERO, "jump": step[0] == "jump", "walk": false}
	if step[0] == "goto":
		input.move = _to_goal(step[1]).limit_length(1.0)
		input.walk = step[2]
		input.jump = _hero.is_on_wall() and _hero.is_on_floor()
	return input


## From the hero to a place on the floor, as stick input. The demo keeps the
## camera where it starts, so the floor's x and z are the stick's x and y.
func _to_goal(place: Vector2) -> Vector2:
	return place - Vector2(_hero.position.x, _hero.position.z)
