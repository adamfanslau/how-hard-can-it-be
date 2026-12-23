class_name Kit
extends RefCounted
## Loads the models of the puzzle parts (drawn by art/blender/lib/parts.py) in
## the game's look, and gives a part hold of the pieces it moves or recolours.
## The pieces are found by the names listed at the top of parts.py.

const MODELS: String = "res://assets/models/props/%s.glb"


## A fresh copy of a part's model, standing on the origin and facing +Z.
static func model(name: String) -> Node3D:
	var result: Node3D = (load(MODELS % name) as PackedScene).instantiate()
	ToonLook.apply(result, ToonLook.OUTLINE_PROP)
	ToonLook.dress_part(result, name)
	return result


static func piece(a_model: Node3D, name: String) -> MeshInstance3D:
	return a_model.find_child(name, true, false) as MeshInstance3D


## Puts the named pieces under a new node at `at`, so that turning or moving
## that node turns or moves them about that point.
static func pivot(a_model: Node3D, names: Array[String], at: Vector3 = Vector3.ZERO) -> Node3D:
	var result: Node3D = Node3D.new()
	result.position = at
	a_model.add_child(result)
	for name: String in names:
		var node: MeshInstance3D = piece(a_model, name)
		node.get_parent().remove_child(node)
		result.add_child(node)
		node.position -= at
	return result


## Sets the colour of a lamp made by `lamp`. In the richer looks, a lamp whose
## colour says it is lit also glows.
static func shine(material: StandardMaterial3D, colour: Color) -> void:
	material.albedo_color = ToonLook.lamp(colour)


## Takes a piece out of its model, to be put somewhere else.
static func take(a_model: Node3D, name: String) -> MeshInstance3D:
	var node: MeshInstance3D = piece(a_model, name)
	node.get_parent().remove_child(node)
	return node


## Gives one piece a material of its own, so that its colour can change, and
## returns it. A piece that `glows` ignores light and shadow, like a lamp.
static func lamp(
	a_model: Node3D, name: String, colour: Color, glows: bool = true
) -> StandardMaterial3D:
	var node: MeshInstance3D = piece(a_model, name)
	var material: StandardMaterial3D = Greybox.material(colour)
	if glows:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = ToonLook.lamp(colour)
	for surface: int in node.mesh.get_surface_count():
		node.set_surface_override_material(surface, material)
	return material


## An invisible box that stops the hero, centred on `at`.
static func blocker(size: Vector3, at: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var result: StaticBody3D = StaticBody3D.new()
	result.position = at
	result.add_child(Greybox.collider(size))
	return result
