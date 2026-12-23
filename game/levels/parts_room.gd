extends Node3D
## A plain room for trying the four parts of Gate P, each with something
## small to do, and all four feeding one rack: a conveyor that takes a crate
## where the temp cannot go, two valves and their pipes, a cable that is only
## long enough the short way round, and a board of gears. Greybox: blocks,
## and the parts' own models.
##
## After the scene's `--`: `--demo` plays a scripted run of all four,
## `--solved` starts with everything done, and `--view=belt` (or `valves`,
## `cable`, `gears`, `all`) looks at one of them from a fixed place, for the
## review board's pictures.

const PARTS: String = "res://mechanics/%s.tscn"
const GLASS: Color = Color(0.5, 0.82, 0.77, 0.3)
## Where each fixed view looks from, and at.
const VIEWS: Dictionary = {
	"belt": [Vector3(-7.0, 5.2, 6.6), Vector3(-7.0, 0.3, -0.4)],
	"valves": [Vector3(-2.6, 3.4, 2.4), Vector3(-2.4, 0.5, -3.2)],
	"cable": [Vector3(4.3, 6.2, 3.6), Vector3(4.3, 0.2, -2.6)],
	"gears": [Vector3(8.3, 2.6, 2.2), Vector3(8.3, 0.95, -3.7)],
	"all": [Vector3(0.3, 13.5, 13.0), Vector3(0.3, 0.0, -1.2)],
}
## The scripted run: see Autopilot for what a step is.
const DEMO: Array[Array] = [
	["wait", 1.0],
	# The belt: the crate rides through the hatch onto the pedal.
	["goto", Vector2(-8.3, -1.5), false],
	["use"],
	["wait", 4.6],
	# The valves: first down the drain, then to the rack.
	["goto", Vector2(-3.9, -2.4), false],
	["use"],
	["wait", 2.4],
	["goto", Vector2(-2.2, -2.4), false],
	["use"],
	["wait", 2.4],
	# The cable: the long way round runs out; the short way reaches.
	["goto", Vector2(2.7, -1.8), false],
	["use"],
	["wait", 0.4],
	["goto", Vector2(3.5, -1.2), false],
	["goto", Vector2(5.4, -1.2), false],
	["move", Vector2(0.25, -1.0), 1.5],
	["wait", 1.0],
	["goto", Vector2(5.4, -1.2), false],
	["goto", Vector2(3.5, -1.2), false],
	["goto", Vector2(3.45, -3.5), false],
	["goto", Vector2(5.2, -3.5), false],
	["goto", Vector2(5.8, -2.9), false],
	["use"],
	["wait", 1.6],
	# The gears: small, large, small.
	["goto", Vector2(7.4, -0.9), false],
	["use"],
	["goto", Vector2(7.8, -2.6), false],
	["use"],
	["goto", Vector2(8.4, -0.6), false],
	["use"],
	["goto", Vector2(8.3, -2.6), false],
	["use"],
	["goto", Vector2(9.4, -0.9), false],
	["use"],
	["goto", Vector2(8.8, -2.6), false],
	["use"],
	["wait", 1.0],
	["goto", Vector2(8.3, -1.6), false],
	["wait", 1.5],
	# Back to the rack, which all four have started.
	["goto", Vector2(1.9, -0.6), false],
	["goto", Vector2(1.2, -1.4), false],
	["wait", 0.6],
	["emote", &"Celebrate", &"Happy", 2.4],
	["wait", 2.0],
]

var _prompt: Label
var _solved: bool = false

@onready var _hero: Hero = $Hero


func _ready() -> void:
	Controls.ensure()
	$WorldEnvironment.environment = ToonLook.environment()
	ToonLook.light($Sun)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_solved = args.has("--solved")
	_block("shell_floor", Vector3(0.3, -0.1, 0.0), Vector3(22.0, 0.2, 8.4), Color("bcc6d6"))
	_block("shell_wall", Vector3(0.3, 1.5, -4.0), Vector3(22.0, 3.0, 0.2), Color("f4f1ea"))
	_block("shell_skirting", Vector3(0.3, 0.15, -3.88), Vector3(22.0, 0.3, 0.06), Color("7fd1c4"))
	_belt()
	_valves()
	_part("machine", "Rack", Vector3(0.8, 0.0, -3.4), {&"model": &"rack"})
	_cable()
	_gears()
	# The rack's four lights, in the order the parts stand in the room.
	_wire(
		"Pedal",
		"Rack",
		[Vector3(-5.3, 0.0, 2.4), Vector3(0.0, 0.0, 2.4)],
		Vector3.ZERO,
		Vector3(-0.8, 0.0, 0.5)
	)
	_join(
		"pipe",
		"RackPipe",
		{
			&"source": NodePath("../Diverter"),
			&"target": NodePath("../Rack"),
			&"from_offset": Valve.OUT,
			&"to_offset": Vector3(-1.2, 0.4, 0.1),
		}
	)
	_wire("Outlet", "Rack", [], Vector3.ZERO, Vector3(1.2, 0.0, -0.4))
	_wire(
		"Board",
		"Rack",
		[Vector3(6.55, 0.0, -0.9), Vector3(1.6, 0.0, -0.9)],
		Vector3(-1.75, 0.0, 0.3),
		Vector3(0.8, 0.0, 0.5)
	)
	for arg: String in args:
		if arg.begins_with("--view=") and VIEWS.has(arg.trim_prefix("--view=")):
			_look_from.call_deferred(VIEWS[arg.trim_prefix("--view=")])
	if args.has("--demo"):
		Autopilot.steer(_hero, DEMO)
		$Hint.hide()
		return
	_prompt = Label.new()
	_prompt.position = Vector2(16.0, 44.0)
	_prompt.add_theme_color_override(&"font_color", Color("1b2440"))
	_prompt.add_theme_font_size_override(&"font_size", 16)
	add_child(_prompt)


func _process(_delta: float) -> void:
	if _prompt:
		_prompt.text = "F: %s" % _hero.focus.prompt_for(_hero) if _hero.focus else ""


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"reset"):
		get_tree().reload_current_scene()


## A conveyor that runs into a glass pen through a hatch too low for the
## temp. One handle runs it, the other turns it round.
func _belt() -> void:
	_part("conveyor", "Belt", Vector3(-7.5, 0.0, 0.5), {&"length": 3})
	_part("crate", "Crate", Vector3(-8.5, 0.0, 0.5))
	_part("pressure_plate", "Pedal", Vector3(-5.3, 0.0, 0.5))
	_part("lever", "BeltLever", Vector3(-8.3, 0.0, -2.4), {&"on": _solved})
	_part("lever", "TurnLever", Vector3(-6.7, 0.0, -2.4))
	_wire(
		"BeltLever",
		"Belt",
		[Vector3(-8.3, 0.0, -1.3), Vector3(-7.75, 0.0, -1.3)],
		Vector3.ZERO,
		Conveyor.RUN_AT
	)
	_wire("TurnLever", "Belt/Reverse", [Vector3(-6.7, 0.0, -1.3), Vector3(-7.25, 0.0, -1.3)])
	var tall: float = 1.7
	_block("shell_pen_back", Vector3(-5.4, tall / 2.0, -0.2), Vector3(1.92, tall, 0.12), GLASS)
	_block("shell_pen_front", Vector3(-5.4, tall / 2.0, 1.2), Vector3(1.92, tall, 0.12), GLASS)
	_block("shell_pen_end", Vector3(-4.5, tall / 2.0, 0.5), Vector3(0.12, tall, 1.28), GLASS)
	_block("shell_pen_hatch", Vector3(-6.3, 1.21, 0.5), Vector3(0.12, 0.98, 1.28), GLASS)


## A valve on the mains, and a diverter after it that sends the flow down
## the drain until it is turned to the rack.
func _valves() -> void:
	_part("valve", "Mains", Vector3(-3.9, 0.0, -3.3), {&"open": _solved})
	_part("valve", "Diverter", Vector3(-2.2, 0.0, -3.3), {&"diverter": true, &"open": _solved})
	var drain: Powered = Powered.new()
	drain.name = "Drain"
	drain.position = Vector3(-2.2, 0.0, -3.86)
	add_child(drain)
	_block("shell_drain", Vector3(-2.2, 0.55, -3.86), Vector3(0.36, 0.36, 0.1), Color("56617e"))
	_join(
		"pipe",
		"MainsPipe",
		{
			&"source": NodePath("../Mains"),
			&"target": NodePath("../Diverter"),
			&"from_offset": Valve.OUT,
			&"to_offset": Valve.IN,
		}
	)
	_join(
		"pipe",
		"DrainPipe",
		{
			&"source": NodePath("../Diverter/Branch"),
			&"target": NodePath("../Drain"),
			&"to_offset": Vector3(0.0, 0.55, 0.0),
			&"level": 0.55,
		}
	)


## A cable that reaches the socket behind the cabinet, but not round the
## front of it.
func _cable() -> void:
	_block("shell_cabinet", Vector3(4.4, 0.6, -2.4), Vector3(1.0, 1.2, 1.4), Color("b7aceb"))
	var socket: Dictionary = {&"holds": NodePath("../Cable/Plug")} if _solved else {}
	_part("cable", "Cable", Vector3(2.7, 0.0, -3.4), {&"length": 4.2})
	_part("plug_socket", "Outlet", Vector3(5.8, 0.0, -3.8), socket)


## A board whose three pegs take a small, a large and a small gear.
func _gears() -> void:
	var sizes: Array[Gear.Size] = [Gear.Size.SMALL, Gear.Size.LARGE, Gear.Size.SMALL]
	var places: Array[Vector3] = [
		Vector3(7.4, 0.0, -1.6), Vector3(8.4, 0.0, -1.3), Vector3(9.4, 0.0, -1.6)
	]
	var hung: Array[NodePath] = []
	for index: int in sizes.size():
		_part("gear", "Gear%d" % index, places[index], {&"size": sizes[index]})
		if _solved:
			hung.append(NodePath("../Gear%d" % index))
	_part(
		"gear_board",
		"Board",
		Vector3(8.3, 0.0, -3.75),
		{
			&"drive_at": Vector2(-0.9, 0.95),
			&"goal_at": Vector2(0.9, 0.95),
			&"pegs":
			PackedVector2Array([Vector2(-0.5, 0.95), Vector2(0.0, 0.95), Vector2(0.5, 0.95)]),
			&"hung": hung,
		}
	)


func _part(scene: String, part_name: String, at: Vector3, values: Dictionary = {}) -> Node3D:
	var part: Node3D = (load(PARTS % scene) as PackedScene).instantiate()
	part.name = part_name
	part.position = at
	for key: StringName in values:
		part.set(key, values[key])
	add_child(part)
	return part


## A wire or a pipe, with its settings.
func _join(scene: String, part_name: String, values: Dictionary) -> void:
	_part(scene, part_name, Vector3.ZERO, values)


func _wire(
	from: String,
	to: String,
	route: Array[Vector3],
	from_offset: Vector3 = Vector3.ZERO,
	to_offset: Vector3 = Vector3.ZERO
) -> void:
	_join(
		"wire",
		"Wire%sTo%s" % [from, to.replace("/", "")],
		{
			&"source": NodePath("../" + from),
			&"target": NodePath("../" + to),
			&"route": PackedVector3Array(route),
			&"from_offset": from_offset,
			&"to_offset": to_offset,
		}
	)


func _look_from(view: Array) -> void:
	var camera: Camera3D = Camera3D.new()
	camera.fov = 40.0
	add_child(camera)
	camera.look_at_from_position(view[0], view[1])
	camera.make_current()
	$Hint.hide()
	if _prompt:
		_prompt.hide()


## A box you can stand on. The name starts with "shell_" so it gets no
## outline. A colour that lets light through makes glass.
func _block(block_name: String, centre: Vector3, size: Vector3, colour: Color) -> void:
	var body: StaticBody3D = Greybox.solid(size, colour, centre)
	body.name = block_name
	if colour.a < 1.0:
		var pane: MeshInstance3D = body.get_child(0) as MeshInstance3D
		var glass: StandardMaterial3D = (pane.mesh as BoxMesh).material as StandardMaterial3D
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	add_child(body)
