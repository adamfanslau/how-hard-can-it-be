class_name RoomLight
extends RefCounted
## What light does in a room, beyond the sun and its shadows: a soft dark
## patch where a thing meets the floor, and daylight coming in at a window,
## with dust in it. Part of the richer look (ToonLook.Level.LIGHT); a level
## does not call this, ToonLook.dress does.

## Shade under a thing: how far it reaches beyond the thing's footprint, in
## metres, and how dark it is at most.
const SHADE_REACH: float = 0.2
const SHADE_REACH_WALL: float = 0.5
const SHADE_DARK: float = 0.4
const SHADE_DARK_WALL: float = 0.26
## Things flatter than this lie on the floor and get no shade: a rug, a mat.
const FLAT: float = 0.06
## Height above the floor of the shade, and of the patch daylight makes. A rug
## is 16 mm thick.
const SHADE_UP: float = 0.02
const PATCH_UP: float = 0.024
const DAYLIGHT: Color = Color("fff3d6")


## Puts shade under every piece of a room's model that stands on the floor.
static func ground_room(model: Node3D) -> void:
	var look: StandardMaterial3D = _shade_look()
	for node: Node in model.get_children():
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh == null:
			continue
		var name: String = String(mesh.name)
		if name.begins_with("prop_"):
			_shade(mesh, mesh.get_aabb(), SHADE_REACH, false, look)
		elif name.begins_with("shell_") and name.ends_with("_wall"):
			_shade(mesh, mesh.get_aabb(), SHADE_REACH_WALL, true, look)


## Puts shade under a puzzle part that stands on the floor. It moves with it.
static func ground_part(model: Node3D) -> void:
	var box: AABB = AABB()
	var first: bool = true
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var own: AABB = mesh.transform * mesh.get_aabb()
		box = own if first else box.merge(own)
		first = false
	if not first:
		_shade(model, box, SHADE_REACH, false, _shade_look())


## Lets daylight in at every window of a room's model: a beam from the window
## to the floor along the sun's direction, the bright patch it makes there,
## and dust drifting in it. A window is a piece named prop_<side>_window...
static func daylight(model: Node3D, sun_direction: Vector3) -> void:
	if sun_direction.y > -0.2:
		return
	var beam_look: StandardMaterial3D = _flat(null, true)
	beam_look.vertex_color_use_as_albedo = true
	beam_look.cull_mode = BaseMaterial3D.CULL_DISABLED
	var speck: QuadMesh = _speck()
	for node: Node in model.get_children():
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh == null or not String(mesh.name).contains("window"):
			continue
		var box: AABB = mesh.get_aabb()
		# The wall a window is on is the direction it is thinnest in.
		var across: Vector3 = Vector3.RIGHT if box.size.x < box.size.z else Vector3.BACK
		var middle: Vector3 = box.get_center()
		var inward: Vector3 = -across if middle.dot(across) > 0.0 else across
		if sun_direction.dot(inward) < 0.15:
			continue
		_beam(mesh, box, across, sun_direction, beam_look, speck)


static func _shade(
	parent: Node3D, box: AABB, reach: float, wall: bool, look: StandardMaterial3D
) -> void:
	if box.position.y > FLAT or box.size.y < FLAT:
		return
	# Full under the thing, fading to nothing `reach` beyond its edge.
	var dark: Color = Color(ToonLook.OUTLINE_COLOUR, SHADE_DARK_WALL if wall else SHADE_DARK)
	var none: Color = Color(ToonLook.OUTLINE_COLOUR, 0.0)
	var inner: Array[Vector3] = []
	var outer: Array[Vector3] = []
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		var point: Vector3 = Vector3(
			box.position.x + box.size.x * corner.x, SHADE_UP, box.position.z + box.size.z * corner.y
		)
		inner.append(point)
		outer.append(point + Vector3(corner.x * 2.0 - 1.0, 0.0, corner.y * 2.0 - 1.0) * reach)
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_quad(tool, inner, [dark, dark, dark, dark])
	for i: int in 4:
		var j: int = (i + 1) % 4
		_quad(tool, [outer[i], outer[j], inner[j], inner[i]], [none, none, dark, dark])
	var shade: MeshInstance3D = MeshInstance3D.new()
	shade.name = "shade"
	shade.mesh = tool.commit()
	shade.material_override = look
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(shade)


static func _shade_look() -> StandardMaterial3D:
	var result: StandardMaterial3D = _flat(null, false)
	result.vertex_color_use_as_albedo = true
	result.cull_mode = BaseMaterial3D.CULL_DISABLED
	return result


## The beam of one window, the patch on the floor and the dust, as children
## of the window so that they hide with its wall.
static func _beam(
	window: MeshInstance3D,
	box: AABB,
	across: Vector3,
	towards: Vector3,
	look: StandardMaterial3D,
	speck: QuadMesh
) -> void:
	var along: Vector3 = Vector3.BACK if across == Vector3.RIGHT else Vector3.RIGHT
	var middle: Vector3 = box.get_center()
	# The glass, a little inside the frame.
	var half_wide: float = box.size.dot(along) / 2.0 - 0.07
	var low: float = box.position.y + 0.1
	var high: float = box.end.y - 0.07
	var corners: Array[Vector3] = []
	for corner: Vector2 in [Vector2(-1, low), Vector2(1, low), Vector2(1, high), Vector2(-1, high)]:
		corners.append(Vector3(middle.x, corner.y, middle.z) + along * half_wide * corner.x)
	var landed: Array[Vector3] = []
	for corner: Vector3 in corners:
		var floor_point: Vector3 = corner + towards * (corner.y / -towards.y)
		landed.append(Vector3(floor_point.x, PATCH_UP, floor_point.z))

	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bright: Color = Color(DAYLIGHT, 0.11)
	var faint: Color = Color(DAYLIGHT, 0.0)
	for i: int in 4:
		var j: int = (i + 1) % 4
		_quad(tool, [corners[i], corners[j], landed[j], landed[i]], [bright, bright, faint, faint])
	var patch: Color = Color(DAYLIGHT, 0.2)
	_quad(tool, landed, [patch, patch, patch, patch])
	var beam: MeshInstance3D = MeshInstance3D.new()
	beam.name = "daylight"
	beam.mesh = tool.commit()
	beam.material_override = look
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	window.add_child(beam)
	window.add_child(_dust(corners, landed, speck))


static func _quad(tool: SurfaceTool, points: Array[Vector3], colours: Array[Color]) -> void:
	for index: int in [0, 1, 2, 0, 2, 3]:
		tool.set_color(colours[index])
		tool.add_vertex(points[index])


## Specks of dust that drift about in a beam and catch the light.
static func _dust(top: Array[Vector3], bottom: Array[Vector3], speck: QuadMesh) -> CPUParticles3D:
	var box: AABB = AABB(top[0], Vector3.ZERO)
	for point: Vector3 in top + bottom:
		box = box.expand(point)
	var fade: Gradient = Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
	fade.colors = PackedColorArray(
		[Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)]
	)
	var dust: CPUParticles3D = CPUParticles3D.new()
	dust.name = "dust"
	dust.mesh = speck
	dust.amount = 36
	dust.lifetime = 7.0
	dust.preprocess = 7.0
	dust.randomness = 1.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = box.size * 0.3
	dust.gravity = Vector3(0.0, -0.004, 0.0)
	dust.direction = Vector3(0.3, 0.2, 1.0)
	dust.spread = 180.0
	dust.initial_velocity_min = 0.01
	dust.initial_velocity_max = 0.04
	dust.scale_amount_min = 0.5
	dust.scale_amount_max = 1.3
	dust.color_ramp = fade
	dust.position = box.get_center()
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return dust


## One speck of dust: a soft dot that always faces the camera.
static func _speck() -> QuadMesh:
	var look: StandardMaterial3D = _flat(_soft_dot(), true)
	look.albedo_color = Color(DAYLIGHT, 0.75)
	look.vertex_color_use_as_albedo = true
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var result: QuadMesh = QuadMesh.new()
	result.size = Vector2(0.022, 0.022)
	result.material = look
	return result


## A material that is its colour and nothing else: no light, no shadow.
static func _flat(texture: Texture2D, adds: bool) -> StandardMaterial3D:
	var result: StandardMaterial3D = StandardMaterial3D.new()
	result.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	result.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	result.albedo_texture = texture
	if adds:
		result.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return result


static func _soft_dot() -> Texture2D:
	var size: int = 32
	var image: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var middle: Vector2 = Vector2(size - 1, size - 1) / 2.0
	for y: int in size:
		for x: int in size:
			var far: float = Vector2(x, y).distance_to(middle) / middle.x
			image.set_pixel(x, y, Color(1, 1, 1, 1.0 - smoothstep(0.2, 1.0, far)))
	return ImageTexture.create_from_image(image)
