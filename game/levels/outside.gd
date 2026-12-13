extends Node3D
## The street outside Clever Clogs AI: an outdoor scene to walk about in, with
## no puzzle in it. The model (art/blender/env/street.py) brings its own
## invisible walls; this script adds the ground and the look.
## `-- --tidy` leaves out the clutter, as in the rooms.

const STREET: PackedScene = preload("res://assets/models/env/street.glb")
## The pavement the hero walks on, and the buildings and kerb that bound it.
const GROUND: Vector3 = Vector3(40.0, 0.2, 12.0)


func _ready() -> void:
	Controls.ensure()
	$WorldEnvironment.environment = ToonLook.environment()
	ToonLook.light($Sun)
	var street: Node3D = STREET.instantiate()
	add_child(street)
	ToonLook.apply(street, ToonLook.OUTLINE_PROP)
	if OS.get_cmdline_user_args().has("--tidy"):
		for node: Node in street.get_children():
			if String(node.name).split("_").has("clutter"):
				node.queue_free()
	add_child(Kit.blocker(GROUND, Vector3(0.0, -GROUND.y / 2.0, 1.0)))
	if $Hero.build != Session.build:
		$Hero.set_build(Session.build)
