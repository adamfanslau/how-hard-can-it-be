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
## The scripted run: see Autopilot for what a step is.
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
		Autopilot.steer(_hero, DEMO, true)
		$Hint.hide()


func _process(_delta: float) -> void:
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
