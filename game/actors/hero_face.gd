class_name HeroFace
extends Node
## Shows a hero's expressions and blinks. Add it as a child of a hero model.
##
## The face is a small mesh with one blend shape per expression, made by
## art/blender/lib/face.py. "Neutral" is the mesh with every shape at zero.

const NEUTRAL: StringName = &"Neutral"
const BLINK: StringName = &"Blink"
const EXPRESSIONS: Array[StringName] = [
	&"Happy", &"Surprised", &"Puzzled", &"Worried", &"Determined", &"Oops"
]

@export var blinks: bool = true
@export var blink_every: Vector2 = Vector2(2.2, 5.0)

var expression: StringName = NEUTRAL

var _mesh: MeshInstance3D
var _change: Tween
var _next_blink: float = 0.0


func _ready() -> void:
	_mesh = find_face_mesh(get_parent())
	_next_blink = randf_range(blink_every.x, blink_every.y)


func _process(delta: float) -> void:
	if not blinks or _mesh == null:
		return
	_next_blink -= delta
	if _next_blink <= 0.0:
		_next_blink = randf_range(blink_every.x, blink_every.y)
		blink()


## True if the face has this expression. "Neutral" always exists.
func has_expression(wanted: StringName) -> bool:
	if wanted == NEUTRAL:
		return true
	return _mesh != null and _mesh.find_blend_shape_by_name(wanted) != -1


## Changes to an expression over `seconds`. Zero changes at once.
func show_expression(wanted: StringName, seconds: float = 0.12) -> void:
	if _mesh == null or not has_expression(wanted):
		return
	expression = wanted
	if _change:
		_change.kill()
	if seconds <= 0.0:
		for shape: StringName in EXPRESSIONS:
			set_weight(shape, 1.0 if shape == wanted else 0.0)
		return
	_change = create_tween().set_parallel(true)
	for shape: StringName in EXPRESSIONS:
		if _mesh.find_blend_shape_by_name(shape) == -1:
			continue
		var target: float = 1.0 if shape == wanted else 0.0
		_change.tween_property(_mesh, "blend_shapes/%s" % shape, target, seconds)


func blink(seconds: float = 0.16) -> void:
	if _mesh == null or _mesh.find_blend_shape_by_name(BLINK) == -1:
		return
	var path: String = "blend_shapes/%s" % BLINK
	var lids: Tween = create_tween()
	lids.tween_property(_mesh, path, 1.0, seconds * 0.4)
	lids.tween_property(_mesh, path, 0.0, seconds * 0.6)


## How much of a shape is showing, from 0 to 1.
func weight(shape: StringName) -> float:
	if _mesh == null:
		return 0.0
	var index: int = _mesh.find_blend_shape_by_name(shape)
	return _mesh.get_blend_shape_value(index) if index != -1 else 0.0


## Sets one shape directly, from 0 to 1, leaving the others alone.
func set_weight(shape: StringName, value: float) -> void:
	if _mesh == null:
		return
	var index: int = _mesh.find_blend_shape_by_name(shape)
	if index != -1:
		_mesh.set_blend_shape_value(index, value)


## The first mesh under `node` that has blend shapes.
static func find_face_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D and node.get_blend_shape_count() > 0:
		return node
	for child: Node in node.get_children():
		var found: MeshInstance3D = find_face_mesh(child)
		if found:
			return found
	return null
