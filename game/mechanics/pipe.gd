class_name Pipe
extends Wire
## A wire for what flows: it joins a source to a Powered target in the same
## way, and is drawn as a pipe along the floor that rises to meet each end.
## Dry, it is grey; flowing, bands of colour run through it from the source
## to the target, so the player can see which way.

const RADIUS: float = 0.06
const FLOW: Shader = preload("res://look/pipe.gdshader")
const COLLAR: Color = Color("d9dce1")

## What is in it.
@export var colour: Color = Color("3f8fd6")
## How high above this node the middle of the pipe runs along the floor.
@export var level: float = 0.07

var _flow: ShaderMaterial


func _show(on: bool) -> void:
	_flow.set_shader_parameter(&"flow", 1.0 if on else 0.0)


func _draw_cable() -> void:
	_flow = ShaderMaterial.new()
	_flow.shader = FLOW
	_flow.set_shader_parameter(&"wet", colour)
	_flow.set_shader_parameter(&"band", colour.lightened(0.45))
	var from: Vector3 = (_source as Node3D).global_position + from_offset
	var to: Vector3 = _target.global_position + to_offset
	var low: float = global_position.y + level
	var points: Array[Vector3] = [from]
	if from.y > low + 0.01:
		points.append(Vector3(from.x, low, from.z))
	if route.is_empty():
		points.append(Vector3(to.x, low, from.z))
	for point: Vector3 in route:
		points.append(Vector3(point.x, maxf(point.y, low), point.z))
	# It rises to meet the target, unless the route has already brought it up.
	if to.y > low + 0.01 and points[-1].y < low + 0.01:
		points.append(Vector3(to.x, low, to.z))
	points.append(to)
	var tube: CylinderMesh = CylinderMesh.new()
	tube.top_radius = RADIUS
	tube.bottom_radius = RADIUS
	tube.height = 1.0
	tube.radial_segments = 10
	tube.rings = 1
	tube.material = _flow
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = RADIUS * 1.3
	ball.height = RADIUS * 2.6
	ball.radial_segments = 10
	ball.rings = 6
	ball.material = Greybox.material(COLLAR)
	var run: float = 0.0
	for index: int in points.size() - 1:
		var a: Vector3 = points[index]
		var b: Vector3 = points[index + 1]
		var span: float = a.distance_to(b)
		if span < 0.001:
			continue
		var piece: MeshInstance3D = MeshInstance3D.new()
		piece.mesh = tube
		add_child(piece)
		piece.global_transform = along(a, b)
		piece.set_instance_shader_parameter(&"span", Vector2(run, span))
		run += span
		if index > 0:
			var joint: MeshInstance3D = MeshInstance3D.new()
			joint.mesh = ball
			add_child(joint)
			joint.global_position = a


## Where a cylinder one metre tall has to be put to reach from `a` to `b`.
static func along(a: Vector3, b: Vector3) -> Transform3D:
	var up: Vector3 = (b - a).normalized()
	var turn: Basis = Basis.IDENTITY
	if up.dot(Vector3.UP) < -0.9999:
		turn = Basis(Vector3.RIGHT, PI)
	elif up.dot(Vector3.UP) < 0.9999:
		turn = Basis(Quaternion(Vector3.UP, up))
	return Transform3D(turn.scaled_local(Vector3(1.0, a.distance_to(b), 1.0)), (a + b) / 2.0)
