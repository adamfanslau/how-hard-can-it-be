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
enum Level { PLAIN, SURFACES, LIGHT, LIFE, BOLD }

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
const GROUNDED_PARTS: Array[String] = [
	"rack", "crate", "lever", "button", "fuse_box", "rig", "parcel", "standee", "fan"
]

## How rough each kind of surface is in the bold look: the lower, the more it
## mirrors. A kind that is not here keeps its model's own roughness.
const BOLD_ROUGH: Dictionary[String, float] = {
	"terrazzo": 0.3,
	"wood": 0.55,
	"brushed": 0.38,
	"carpet": 1.0,
	"fabric": 1.0,
	"plaster": 0.95,
	"cardboard": 0.9,
}

## The bold look draws a room no taller than this many pixels.
const BOLD_TALL: float = 1300.0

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
	if level >= Level.BOLD:
		_bold_environment(result)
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
	if level >= Level.BOLD:
		_bold_sun(sun)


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
static func dress_room(model: Node3D, size: Vector3 = Vector3.ZERO) -> void:
	if level < Level.LIGHT:
		return
	if level >= Level.BOLD:
		_bold_room(model, size)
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
	if level >= Level.LIGHT and not _plus() and name in GROUNDED_PARTS:
		RoomLight.ground_part(model)


static func _restyle(material: StandardMaterial3D) -> void:
	# A material is shared by everything of its colour and comes round again
	# and again. It is styled once for a look, and starts from the model's
	# own values when the look changes (the Looks setting).
	if material.get_meta(&"look", -1) == level:
		return
	_own(material)
	material.set_meta(&"look", level)
	if level >= Level.BOLD:
		_bold_material(material)
		return
	material.metallic = 0.0
	material.roughness = 1.0
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	material.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	if level >= Level.SURFACES:
		_surface(material)
	if level >= Level.LIGHT and material.resource_name.contains("_emit"):
		_brighten(material)


## Puts a material back as its model made it. The first time, remembers that.
static func _own(material: StandardMaterial3D) -> void:
	if not material.has_meta(&"own"):
		var kept: Array = [
			material.albedo_color,
			material.roughness,
			material.metallic,
			material.emission_energy_multiplier,
		]
		material.set_meta(&"own", kept)
		return
	var own: Array = material.get_meta(&"own")
	material.albedo_color = own[0]
	material.roughness = own[1]
	material.metallic = own[2]
	material.emission_energy_multiplier = own[3]
	material.albedo_texture = null
	material.uv1_triplanar = false
	material.uv1_scale = Vector3.ONE
	for mark: StringName in [&"bold", &"brightened"]:
		if material.has_meta(mark):
			material.remove_meta(mark)


## Whether the game shows the plain look of Gate 1 and not the bold one: the
## Looks setting, for a computer the bold look is too much for.
static func is_simple() -> bool:
	return level == Level.PLAIN


## Changes the Looks setting. What is on screen changes when its scene is
## loaded again. A look asked for on the command line stays.
static func set_simple(simple: bool) -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--look="):
			return
	level = Level.PLAIN if simple else Level.BOLD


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


## Whether the bold look has its extras: shade worked out for every corner and
## a floor that mirrors. They need the Forward+ renderer
## (`--rendering-method forward_plus`) and cost about half the frame rate.
## Without them, on the game's own Mobile renderer, shade under things is
## drawn as in the lighter looks and nothing mirrors.
static func _plus() -> bool:
	return level >= Level.BOLD and RenderingServer.get_current_rendering_method() == "forward_plus"


## The bold look: light that behaves like light. Soft shadows from a lamp
## overhead, the sun coming in only at the windows, lamps and machines that
## light what is near them, shine on what is smooth, far things out of focus.
static func _bold_environment(result: Environment) -> void:
	result.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	result.tonemap_white = 3.6
	result.ambient_light_color = Color("b9c9f5")
	result.ambient_light_energy = 0.36
	var sky_look: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_look.sky_top_color = Color("6fb4ea")
	sky_look.sky_curve = 0.35
	sky_look.sky_horizon_color = SKY
	sky_look.ground_bottom_color = Color("bfe1f1")
	sky_look.ground_horizon_color = SKY
	sky_look.sun_angle_max = 0.0
	var sky: Sky = Sky.new()
	sky.sky_material = sky_look
	result.sky = sky
	result.background_mode = Environment.BG_SKY
	result.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# The costly parts are kept cheap: shade in corners is worked out at half
	# size, and the blur of what is far away is the plainest kind.
	RenderingServer.environment_set_ssao_quality(
		RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, 0.5, 2, 50.0, 300.0
	)
	RenderingServer.camera_attributes_set_dof_blur_quality(
		RenderingServer.DOF_BLUR_QUALITY_LOW, false
	)
	RenderingServer.camera_attributes_set_dof_blur_bokeh_shape(RenderingServer.DOF_BOKEH_BOX)
	RenderingServer.directional_shadow_atlas_set_size(4096, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(
		RenderingServer.SHADOW_QUALITY_SOFT_HIGH
	)
	# The Mobile renderer has neither of these two, and says so in the log
	# each time it is asked: they are switched on only where they exist.
	result.ssao_enabled = _plus()
	result.ssao_radius = 0.7
	result.ssao_intensity = 2.4
	result.ssao_power = 1.6
	result.ssr_enabled = _plus()
	result.ssr_max_steps = 32
	result.glow_enabled = true
	result.glow_intensity = 0.9
	result.glow_bloom = 0.04
	result.glow_hdr_threshold = 1.0
	result.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	result.adjustment_enabled = true
	result.adjustment_saturation = 1.22
	result.adjustment_contrast = 1.1


## Out of doors the sun is the light. In a room (`_bold_room` has marked it)
## it only comes in at the windows, strong and low, and shows in the air.
static func _bold_sun(sun: DirectionalLight3D) -> void:
	var indoors: bool = sun.has_meta(&"indoors")
	sun.light_color = Color("ffe2b8") if indoors else Color("ffeccd")
	sun.light_energy = 3.2 if indoors else 1.9
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	sun.light_angular_distance = 0.5
	sun.shadow_opacity = 1.0
	sun.shadow_blur = 1.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 26.0


## A room in the bold look: shut off from the sun but for its windows, with
## the sun turned to shine in at them, and a lamp overhead that lights the
## room evenly, as the sun did in the plainer looks.
static func _bold_room(model: Node3D, size: Vector3) -> void:
	if not model.is_inside_tree() or size == Vector3.ZERO:
		return
	var sun: DirectionalLight3D = _first(model, "DirectionalLight3D") as DirectionalLight3D
	if sun == null:
		return
	var inward: Vector3 = model.global_basis * RoomLight.enclose(model, size)
	sun.set_meta(&"indoors", true)
	if inward != Vector3.ZERO:
		var towards: Vector3 = RoomLight.sun_through(inward)
		sun.look_at_from_position(sun.global_position, sun.global_position + towards)
		RoomLight.daylight(model, model.global_basis.inverse() * towards, false)
	else:
		sun.visible = false
	var windowless: bool = inward == Vector3.ZERO
	var lamp: DirectionalLight3D = DirectionalLight3D.new()
	lamp.name = "Overhead"
	lamp.light_color = Color("fff0d8") if windowless else Color("fff4e4")
	lamp.light_energy = 0.8 if windowless else 0.62
	lamp.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	lamp.shadow_enabled = true
	lamp.shadow_opacity = 0.8
	lamp.shadow_blur = 2.2
	lamp.shadow_caster_mask = ~RoomLight.SUN_ONLY
	lamp.directional_shadow_max_distance = 26.0
	model.add_child(lamp)
	# Shadows fall towards the front of the room, where they are seen.
	lamp.look_at_from_position(Vector3.ZERO, Vector3(0.32, -0.86, 0.4))
	RoomLife.liven(model)
	var scene_look: WorldEnvironment = _first(model, "WorldEnvironment") as WorldEnvironment
	if scene_look:
		scene_look.camera_attributes = _bold_lens()
	if not _plus():
		RoomLight.ground_room(model)
		return
	# On a screen with very many pixels the room is drawn smaller and
	# sharpened up to size; the HUD is not, and stays crisp.
	var view: Viewport = model.get_viewport()
	var tall: float = view.get_visible_rect().size.y * view.get_stretch_transform().get_scale().y
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	view.scaling_3d_scale = clampf(BOLD_TALL / maxf(tall, 1.0), 0.5, 1.0)


## What a thing is made of shows in how light lies on it: the model's own
## roughness and metal are kept, and it shines where it is smooth.
static func _bold_material(material: StandardMaterial3D) -> void:
	if material.has_meta(&"bold"):
		return
	material.set_meta(&"bold", true)
	material.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
	material.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	_surface(material)
	var kind: String = material.resource_name.get_slice("-of-", 1)
	if BOLD_ROUGH.has(kind):
		material.roughness = BOLD_ROUGH[kind]
	if material.resource_name.contains("_emit"):
		material.emission_energy_multiplier *= 2.4
	elif material.resource_name.contains("_lit"):
		material.emission_energy_multiplier *= 1.6


## The lens of the bold look: what is far behind the room goes soft, as in a
## photograph of a model.
static func _bold_lens() -> CameraAttributesPractical:
	var lens: CameraAttributesPractical = CameraAttributesPractical.new()
	lens.dof_blur_far_enabled = true
	lens.dof_blur_far_distance = 11.0
	lens.dof_blur_far_transition = 9.0
	lens.dof_blur_near_enabled = true
	lens.dof_blur_near_distance = 2.2
	lens.dof_blur_near_transition = 1.6
	lens.dof_blur_amount = 0.06
	return lens


static func _first(from: Node, kind: String) -> Node:
	var found: Array[Node] = from.get_tree().root.find_children("*", kind, true, false)
	return found[0] if not found.is_empty() else null


static func _level_asked() -> Level:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--look="):
			return maxi(0, "pabcd".find(arg.trim_prefix("--look="))) as Level
	return Level.BOLD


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
