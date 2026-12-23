class_name ToonLook
extends RefCounted
## The game's look, approved at Gate 1 (option S-B): two tones per colour and a
## dark line round every object. docs/art-bible.md describes it; this is the
## one place that implements it.
##
## A level calls `environment()` and `light()` once, then `apply()` on each
## model it shows.

## How rich the look is. PLAIN is the look approved at Gate 1, and what the
## game shows. The others are the variants of Gate L, each adding to the one
## before: `-- --look=a` (surfaces), `b` (and light) or `c` (and life) after
## the scene.
enum Level { PLAIN, SURFACES, LIGHT, LIFE }

const OUTLINE_COLOUR: Color = Color("1b2440")
const SKY: Color = Color("cfeaf5")
## Line widths in metres. Heroes get a finer line than furniture and machines.
const OUTLINE_PROP: float = 0.012
const OUTLINE_HERO: float = 0.009
## Parts that never get a line: floors and walls, and the small shapes of a face.
const SHELL_PREFIX: String = "shell_"
const FACE_SUFFIX: String = "_face"
## What a thing can be made of: the last word of its material's name, after
## "-of-" (art/blender/lib/core.py). For each, how many metres one tile covers
## and how much the colour is lifted to make up for the tile's own grey. The
## tiles are made by tools/build_textures.py.
const SURFACES: Dictionary[String, Array] = {
	"wood": [1.2, 1.2],
	"carpet": [0.9, 1.19],
	"fabric": [0.7, 1.14],
	"plaster": [2.0, 1.09],
	"terrazzo": [1.6, 1.02],
	"cardboard": [1.0, 1.1],
	"brushed": [1.0, 1.16],
}
const TILE: String = "res://assets/textures/surface_%s.png"
## The puzzle parts that stand on the floor, and so get shade under them.
const GROUNDED_PARTS: Array[String] = ["rack", "crate", "lever", "button", "fuse_box"]

## How many times brighter than its colour a lamp is in the richer looks.
const LAMP_BRIGHT: float = 2.0

static var level: Level = _level_asked()


static func environment() -> Environment:
	var result: Environment = Environment.new()
	result.background_mode = Environment.BG_COLOR
	result.background_color = SKY
	result.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	result.ambient_light_color = Color.WHITE
	result.ambient_light_energy = 0.55
	if level >= Level.LIGHT:
		# Shade leans a little blue, sunlight a little warm, and what is lit
		# from inside (screens, lamps) glows.
		result.ambient_light_color = Color("e6edff")
		result.glow_enabled = true
		result.glow_intensity = 0.7
		result.glow_bloom = 0.0
		result.glow_hdr_threshold = 1.0
		result.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
		result.adjustment_enabled = true
		result.adjustment_saturation = 1.06
		result.adjustment_contrast = 1.03
	return result


static func light(sun: DirectionalLight3D) -> void:
	sun.light_color = Color.WHITE
	sun.light_energy = 0.72
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.55
	sun.shadow_blur = 0.6
	if level >= Level.LIGHT:
		sun.light_color = Color("fff3de")
		sun.light_energy = 0.78
		sun.shadow_blur = 1.2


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


## What a room's model gets beyond its materials: shade where things stand,
## daylight at the windows. Nothing in the plain look.
static func dress_room(model: Node3D) -> void:
	if level < Level.LIGHT:
		return
	RoomLight.ground_room(model)
	if not model.is_inside_tree():
		return
	var suns: Array[Node] = model.get_tree().root.find_children(
		"*", "DirectionalLight3D", true, false
	)
	if not suns.is_empty():
		RoomLight.daylight(model, -(suns[0] as DirectionalLight3D).global_basis.z)
	if level >= Level.LIFE:
		RoomLife.liven(model)


## The same for a puzzle part's model. Only parts that stand on the floor.
static func dress_part(model: Node3D, name: String) -> void:
	if level >= Level.LIGHT and name in GROUNDED_PARTS:
		RoomLight.ground_part(model)


static func _restyle(material: StandardMaterial3D) -> void:
	material.metallic = 0.0
	material.roughness = 1.0
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	material.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	if level >= Level.SURFACES:
		_surface(material)
	if level >= Level.LIGHT and material.resource_name.contains("_emit"):
		_brighten(material)


## Lays the tile of what the thing is made of over its colour. The models have
## no texture coordinates, so the tile is laid by position, from three sides.
static func _surface(material: StandardMaterial3D) -> void:
	var kind: String = material.resource_name.get_slice("-of-", 1)
	# A material is shared by everything of its colour, and comes round again.
	if not SURFACES.has(kind) or material.albedo_texture != null:
		return
	var metres: float = SURFACES[kind][0]
	var lift: float = SURFACES[kind][1]
	material.albedo_texture = load(TILE % kind)
	material.albedo_color = Color(
		material.albedo_color.r * lift,
		material.albedo_color.g * lift,
		material.albedo_color.b * lift
	)
	material.uv1_triplanar = true
	material.uv1_triplanar_sharpness = 4.0
	material.uv1_scale = Vector3.ONE / metres
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


## The colour to give a lamp that should show `colour`. In the richer looks a
## lamp that is lit (bright and strong, not the grey of a dead light) is
## brighter than white, which is where the glow starts.
static func lamp(colour: Color) -> Color:
	if level < Level.LIGHT or colour.s <= 0.45 or colour.v <= 0.6:
		return colour
	return Color(colour.r * LAMP_BRIGHT, colour.g * LAMP_BRIGHT, colour.b * LAMP_BRIGHT, colour.a)


## Lifts what is lit from inside above white, which is where the glow starts.
static func _brighten(material: StandardMaterial3D) -> void:
	if material.has_meta(&"brightened"):
		return
	material.set_meta(&"brightened", true)
	material.emission_energy_multiplier *= 1.7


static func _level_asked() -> Level:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--look="):
			return maxi(0, "pabc".find(arg.trim_prefix("--look="))) as Level
	return Level.PLAIN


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
