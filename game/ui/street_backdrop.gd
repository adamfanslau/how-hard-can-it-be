class_name StreetBackdrop
extends Node3D
## The street outside the first workplace before the van has come, seen from
## across the road by a camera that drifts to and fro. The title screen and
## the rota stand in front of it.

const STREET: PackedScene = preload("res://assets/models/env/street.glb")
## The camera drifts along the street between these two, looking at the same spot.
const CAMERA_FROM: Vector3 = Vector3(-4.0, 3.4, 18.5)
const CAMERA_TO: Vector3 = Vector3(4.0, 3.4, 18.5)
const AIM: Vector3 = Vector3(0.0, 1.7, 0.0)
const DRIFT_SECONDS: float = 26.0
## How wide the model's road is, a little short so that copies overlap.
const ROAD_WIDTH: float = 6.9

var camera: Camera3D

## How far along its drift the camera is, from 0 to 1.
var _drift: float = 0.0


func _ready() -> void:
	var environment: WorldEnvironment = WorldEnvironment.new()
	environment.environment = ToonLook.environment()
	add_child(environment)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 50.0
	ToonLook.light(sun)
	add_child(sun)
	var street: Node3D = STREET.instantiate()
	add_child(street)
	ToonLook.apply(street, ToonLook.OUTLINE_PROP)
	var van: Node3D = street.find_child("prop_van", true, false)
	if van:
		van.hide()
	# The camera stands in the road and sees past its near edge: more road.
	var road: Node3D = street.find_child("shell_road", true, false)
	for lane: int in [1, 2] if road else []:
		var more: Node3D = road.duplicate()
		more.position.z += ROAD_WIDTH * lane
		road.get_parent().add_child(more)
	camera = Camera3D.new()
	camera.fov = 36.0
	add_child(camera)
	camera.make_current()
	var drift: Tween = create_tween().set_loops()
	drift.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	drift.tween_property(self, "_drift", 1.0, DRIFT_SECONDS)
	drift.tween_property(self, "_drift", 0.0, DRIFT_SECONDS)


func _process(_delta: float) -> void:
	camera.look_at_from_position(CAMERA_FROM.lerp(CAMERA_TO, _drift), AIM)
