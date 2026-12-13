extends Node3D
## Every puzzle part of the kit, twice: a row switched off and a row switched
## on, wired up so the cables show both states too. Photographed for the
## review board by `make env-shots`.

const PARTS: String = "res://mechanics/%s.tscn"
## How far the two rows are from the middle, and the cables from their row.
const ROW: float = 2.6
const OFF_INK: Color = Color("5b6478")
const ON_INK: Color = Color("1f9a8e")
## Where each part stands along a row, with the name written below it.
const PLACES: Dictionary = {
	"fuse box": -6.5,
	"lever": -5.2,
	"pedal": -3.8,
	"machine": -0.5,
	"door": 2.3,
	"lift": 4.7,
	"button": 6.5,
	"exit mat": 8.0,
}


func _ready() -> void:
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = ToonLook.environment()
	add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, 28.0, 0.0)
	sun.shadow_enabled = true
	add_child(sun)
	ToonLook.light(sun)
	add_child(Greybox.solid(Vector3(40.0, 0.2, 40.0), Color("cfd9e8"), Vector3(0.0, -0.1, 0.0)))
	var camera: Camera3D = Camera3D.new()
	camera.fov = 20.0
	add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 21.0, 26.4), Vector3(0.0, 0.2, 0.9))
	_row("Off", -ROW, false)
	_row("On", ROW, true)
	for part: String in PLACES:
		_write(part, Vector3(PLACES[part], 0.02, ROW + 2.0), 150, UiKit.NAVY)


## One row of parts along x at depth `z`, switched on or left off.
func _row(title: String, z: float, on: bool) -> void:
	var row: Node3D = Node3D.new()
	row.name = title
	row.position.z = z
	add_child(row)
	_write(title, Vector3(-8.2, 0.02, z), 260, ON_INK if on else OFF_INK)

	var fuse: Node3D = _part(row, "carryable", "Fuse", Vector3(PLACES["fuse box"] + 0.7, 0.0, 0.5))
	var fuse_box: Node3D = _part(row, "socket", "FuseBox", Vector3(PLACES["fuse box"], 0.0, 0.0))
	var lever: Node3D = _part(row, "lever", "Lever", Vector3(PLACES["lever"], 0.0, 0.0))
	var pedal: Node3D = _part(row, "pressure_plate", "Pedal", Vector3(PLACES["pedal"], 0.0, 0.0))
	var crate_x: float = PLACES["pedal"] + (0.0 if on else 1.25)
	_part(row, "crate", "Crate", Vector3(crate_x, 0.0, 0.0))
	var machine: Node3D = _part(row, "machine", "Machine", Vector3(PLACES["machine"], 0.0, 0.0))
	machine.set(&"model", &"rack")
	_part(row, "door", "Door", Vector3(PLACES["door"], 0.0, 0.0))
	var lift: Node3D = _part(row, "lift", "Lift", Vector3(PLACES["lift"], 0.0, 0.0))
	lift.set(&"rise", 1.0)
	_part(row, "push_button", "Button", Vector3(PLACES["button"], 0.0, 0.0))
	_part(row, "exit_zone", "Exit", Vector3(PLACES["exit mat"], 0.0, 0.0))
	if on:
		fuse_box.set(&"holds", NodePath("../Fuse"))
		lever.set(&"on", true)
	else:
		fuse.rotation_degrees.y = 20.0
	var x: float = PLACES["machine"]
	_wire(
		row, "FuseBox", "Machine", [Vector3(PLACES["fuse box"], 0, 1.3), Vector3(x - 0.8, 0, 1.3)]
	)
	_wire(row, "Lever", "Machine", [Vector3(PLACES["lever"], 0, 1.0), Vector3(x - 0.4, 0, 1.0)])
	_wire(row, "Pedal", "Machine", [Vector3(PLACES["pedal"], 0, 0.9), Vector3(x, 0, 0.9)])
	_wire(row, "Machine", "Door", [Vector3(x + 0.8, 0, 1.0), Vector3(PLACES["door"], 0, 1.0)])
	_wire(row, "Machine", "Lift", [Vector3(x + 0.4, 0, 1.3), Vector3(PLACES["lift"], 0, 1.3)])
	for wire: Node in row.find_children("Wire*", "", false, false):
		row.move_child(wire, -1)


func _part(row: Node3D, scene: String, title: String, at: Vector3) -> Node3D:
	var part: Node3D = (load(PARTS % scene) as PackedScene).instantiate()
	part.name = title
	part.position = at
	row.add_child.call_deferred(part)
	return part


## A cable from one part of the row to another, through `route` (in the row's
## own measure). It leaves and arrives in line with the route's ends.
func _wire(row: Node3D, from: String, to: String, route: Array[Vector3]) -> void:
	var wire: Node3D = (load(PARTS % "wire") as PackedScene).instantiate()
	wire.name = "Wire%s%s" % [from, to]
	wire.set(&"source", NodePath("../" + from))
	wire.set(&"target", NodePath("../" + to))
	var points: PackedVector3Array = PackedVector3Array()
	for point: Vector3 in route:
		points.append(point + row.position)
	wire.set(&"route", points)
	var from_x: float = PLACES[_place_of(from)]
	var to_x: float = PLACES[_place_of(to)]
	wire.set(&"from_offset", Vector3(route[0].x - from_x, 0.0, 0.0))
	wire.set(&"to_offset", Vector3(route[-1].x - to_x, 0.0, 0.0))
	row.add_child.call_deferred(wire)


func _place_of(title: String) -> String:
	var names: Dictionary = {
		"FuseBox": "fuse box",
		"Lever": "lever",
		"Pedal": "pedal",
		"Machine": "machine",
		"Door": "door",
		"Lift": "lift",
	}
	return names[title]


## Words lying flat on the floor, to be read from the camera.
func _write(words: String, at: Vector3, font_size: int, ink: Color) -> void:
	var label: Label3D = Label3D.new()
	label.text = words
	label.font = UiKit.display(600)
	label.font_size = font_size
	label.pixel_size = 0.002
	label.modulate = ink
	label.outline_size = 0
	label.shaded = false
	label.rotation_degrees.x = -90.0
	label.position = at
	add_child(label)
