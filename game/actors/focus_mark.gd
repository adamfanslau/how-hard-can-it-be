class_name FocusMark
extends Node3D
## Shows what the interact key would use, before it is pressed
## (`Handling.mark`): the thing's outline turns yellow and throbs. While
## something is carried, a ring on the floor shows where it would be put down.

const COLOUR: Color = Color("ffc928")
## How much thicker than its own line a marked thing's line is, and how much
## it throbs on top of that.
const THICKER: float = 2.2
const THROB: float = 0.5

var hero: Hero

var _marked: Node
var _own: Dictionary = {}  # MeshInstance3D -> the outline it had
var _line: StandardMaterial3D
var _width: float = 0.012
var _ring: MeshInstance3D
var _time: float = 0.0


func _ready() -> void:
	top_level = true
	_line = StandardMaterial3D.new()
	_line.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_line.albedo_color = COLOUR
	_line.cull_mode = BaseMaterial3D.CULL_FRONT
	_line.grow = true
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.15
	torus.outer_radius = 0.2
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = COLOUR
	torus.material = paint
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.scale = Vector3(1.0, 0.12, 1.0)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.hide()
	add_child(_ring)


## What is marked now, or null.
func marked() -> Node:
	return _marked


## True while the ring on the floor is shown.
func shows_drop() -> bool:
	return _ring.visible


func _process(delta: float) -> void:
	var wanted: Node = hero.focus if Handling.mark else null
	if wanted != _marked:
		_mark(wanted)
	_time += delta
	_line.grow_amount = _width * (THICKER + THROB * (0.5 + 0.5 * sin(_time * 7.0)))
	var spot: Variant = null
	if Handling.mark and hero.carrying != null and hero.focus == null and hero.is_on_floor():
		spot = hero.drop_spot()
	_ring.visible = spot != null
	if spot != null:
		_ring.global_position = (spot as Vector3) + Vector3.UP * 0.02


func _exit_tree() -> void:
	_mark(null)


func _mark(node: Node) -> void:
	for mesh: Variant in _own:
		if is_instance_valid(mesh):
			(mesh as MeshInstance3D).material_overlay = _own[mesh]
	_own.clear()
	_marked = node
	if node == null:
		return
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	# A handle on something has no shape of its own: mark what it is on.
	if meshes.is_empty() and node.get_parent():
		meshes = node.get_parent().find_children("*", "MeshInstance3D", true, false)
	for found: Node in meshes:
		var mesh: MeshInstance3D = found as MeshInstance3D
		var line: StandardMaterial3D = mesh.material_overlay as StandardMaterial3D
		if line == null or not line.grow:
			continue
		_width = line.grow_amount
		_own[mesh] = line
		mesh.material_overlay = _line
