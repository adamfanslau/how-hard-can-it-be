class_name GlassWall
extends Node3D
## A glass wall between two rooms, so that one can be seen from the other. It
## runs along its own z, from `from` to `to`, and its origin is on the floor.
## An opening is cut out of it from the floor up: a doorway, or a hatch too
## low for the temp. Plain: panes, a rail along the top and a frame round
## every opening.

const THICK: float = 0.12
const GLASS: Color = Color(0.5, 0.82, 0.77, 0.3)
const FRAME: Color = Color("56617e")
const BAR: float = 0.1

@export var from: float = -3.5
@export var to: float = 3.5
@export var tall: float = 2.4
## Each opening as (where it starts, where it ends, how high it is), in order
## along the wall.
@export var openings: PackedVector3Array = PackedVector3Array()


func _ready() -> void:
	var at: float = from
	for opening: Vector3 in openings:
		_pane(at, opening.x, 0.0)
		_pane(opening.x, opening.y, opening.z)
		_bar(opening.x, opening.y, opening.z, opening.z + BAR)
		_bar(opening.x - BAR, opening.x, 0.0, opening.z + BAR)
		_bar(opening.y, opening.y + BAR, 0.0, opening.z + BAR)
		at = opening.y
	_pane(at, to, 0.0)
	_bar(from, to, tall, tall + BAR)


## Glass from one place along the wall to another, from `foot` up to the top.
func _pane(start: float, end: float, foot: float) -> void:
	if end - start < 0.01 or tall - foot < 0.01:
		return
	var size: Vector3 = Vector3(THICK, tall - foot, end - start)
	var centre: Vector3 = Vector3(0.0, (foot + tall) / 2.0, (start + end) / 2.0)
	var body: StaticBody3D = Greybox.solid(size, GLASS, centre)
	# The name starts with "shell_" so that the pane gets no outline.
	body.name = "shell_pane_%d" % get_child_count()
	var mesh: BoxMesh = (body.get_child(0) as MeshInstance3D).mesh as BoxMesh
	(mesh.material as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	add_child(body)


## A bar of the frame, which only shows: the glass is what is in the way.
func _bar(start: float, end: float, foot: float, top: float) -> void:
	var size: Vector3 = Vector3(THICK + 0.06, top - foot, end - start)
	var centre: Vector3 = Vector3(0.0, (foot + top) / 2.0, (start + end) / 2.0)
	var bar: MeshInstance3D = Greybox.box(size, FRAME, centre)
	bar.name = "shell_frame_%d" % get_child_count()
	add_child(bar)
