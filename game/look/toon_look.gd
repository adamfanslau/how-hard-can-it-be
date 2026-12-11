class_name ToonLook
extends RefCounted
## The game's look, approved at Gate 1 (option S-B): two tones per colour and a
## dark line round every object. docs/art-bible.md describes it; this is the
## one place that implements it.
##
## A level calls `environment()` and `light()` once, then `apply()` on each
## model it shows.

const OUTLINE_COLOUR: Color = Color("1b2440")
const SKY: Color = Color("cfeaf5")
## Line widths in metres. Heroes get a finer line than furniture and machines.
const OUTLINE_PROP: float = 0.012
const OUTLINE_HERO: float = 0.009
## Parts that never get a line: floors and walls, and the small shapes of a face.
const SHELL_PREFIX: String = "shell_"
const FACE_SUFFIX: String = "_face"


static func environment() -> Environment:
	var result: Environment = Environment.new()
	result.background_mode = Environment.BG_COLOR
	result.background_color = SKY
	result.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	result.ambient_light_color = Color.WHITE
	result.ambient_light_energy = 0.55
	return result


static func light(sun: DirectionalLight3D) -> void:
	sun.light_color = Color.WHITE
	sun.light_energy = 0.72
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.55
	sun.shadow_blur = 0.6


## Restyles every mesh under `root` and gives it an outline of the given width.
static func apply(root: Node, outline_width: float = OUTLINE_PROP) -> void:
	var outline: StandardMaterial3D = _outline(outline_width)
	for mesh_instance: MeshInstance3D in _mesh_instances(root):
		for surface: int in mesh_instance.mesh.get_surface_count():
			var material: StandardMaterial3D = (
				mesh_instance.mesh.surface_get_material(surface) as StandardMaterial3D
			)
			if material:
				_restyle(material)
		if _wants_outline(mesh_instance, root):
			mesh_instance.material_overlay = outline


static func _restyle(material: StandardMaterial3D) -> void:
	material.metallic = 0.0
	material.roughness = 1.0
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	material.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON


## The line is the object's own shape, grown a little, drawn inside out in one
## flat colour behind it.
static func _outline(width: float) -> StandardMaterial3D:
	var outline: StandardMaterial3D = StandardMaterial3D.new()
	outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outline.albedo_color = OUTLINE_COLOUR
	outline.cull_mode = BaseMaterial3D.CULL_FRONT
	outline.grow = true
	outline.grow_amount = width
	return outline


static func _wants_outline(mesh_instance: MeshInstance3D, root: Node) -> bool:
	if String(mesh_instance.name).ends_with(FACE_SUFFIX):
		return false
	var current: Node = mesh_instance
	while current != null:
		if String(current.name).begins_with(SHELL_PREFIX):
			return false
		if current == root:
			break
		current = current.get_parent()
	return true


static func _mesh_instances(node: Node) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	if node is MeshInstance3D:
		found.append(node)
	for child: Node in node.get_children():
		found.append_array(_mesh_instances(child))
	return found
