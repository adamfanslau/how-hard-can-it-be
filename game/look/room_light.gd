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
## The bold look. What stands between the sun and a room is on a layer of its
## own, so that the lamp overhead can shine through the ceiling.
const SUN_ONLY: int = 1 << 9
const BLOCK_THICK: float = 0.2
## How much of a window is frame, on each side.
const FRAME: float = 0.07
## Where the sun stands when it shines in at a window: degrees above the
## horizon, and degrees to one side of straight in.
const SUN_HIGH: float = 34.0
const SUN_ASIDE: float = -28.0
## The sky's own light, coming in at a window.
const SKYLIGHT: Color = Color("cfe4ff")
const SIDES: Dictionary[String, Vector3] = {
	"north": Vector3(0, 0, -1),
	"south": Vector3(0, 0, 1),
	"east": Vector3(1, 0, 0),
	"west": Vector3(-1, 0, 0),
}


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


## Shuts a room off from the sun, except at its windows: a ceiling and four
## walls that nobody sees and that only cast the sun's shadow, with a hole at
## every piece named prop_<side>_window... `size` is the room's inside. Gives
## the direction that points into the room from its windows, or nothing for
## a room without any.
static func enclose(model: Node3D, size: Vector3) -> Vector3:
	var holes: Dictionary[String, Array] = {}
	for node: Node in model.get_children():
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh == null:
			continue
		var name: String = String(mesh.name)
		if name.begins_with("shell_"):
			# The real walls come and go with the camera; the light must not.
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif name.begins_with("prop_") and _hangs_flat(mesh):
			# A sign or a picture high on a wall would throw its shadow on the
			# floor in front of a wall that throws none.
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if name.begins_with("prop_") and name.contains("window"):
			var side: String = name.get_slice("_", 1)
			if not holes.has(side):
				holes[side] = []
			holes[side].append(mesh.transform * mesh.get_aabb())
			# The pane is glass: the sun comes through it, and the sky's light.
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var sky: OmniLight3D = OmniLight3D.new()
			sky.name = "skylight"
			sky.light_color = SKYLIGHT
			sky.light_energy = 0.9
			sky.omni_range = 3.6
			sky.omni_attenuation = 1.4
			sky.light_specular = 0.0
			var inside: Vector3 = SIDES.get(side, Vector3.ZERO) * -0.7
			sky.position = mesh.get_aabb().get_center() + mesh.transform.basis.inverse() * inside
			mesh.add_child(sky)
	var shell: Node3D = Node3D.new()
	shell.name = "sun_shell"
	model.add_child(shell)
	var lid: Vector3 = Vector3(size.x + BLOCK_THICK * 2.0, BLOCK_THICK, size.z + BLOCK_THICK * 2.0)
	_block(shell, Vector3(0.0, size.y + BLOCK_THICK / 2.0, 0.0), lid)
	var inward: Vector3 = Vector3.ZERO
	for side: String in SIDES:
		var outward: Vector3 = SIDES[side]
		var along: Vector3 = Vector3(absf(outward.z), 0.0, absf(outward.x))
		var half: float = (size * along).length() / 2.0 + BLOCK_THICK
		var wall: Callable = func(from: float, to: float, low: float, high: float) -> void:
			if to - from < 0.01 or high - low < 0.01:
				return
			var slab: Vector3 = (
				along * (to - from) + outward.abs() * BLOCK_THICK + Vector3.UP * (high - low)
			)
			var out: float = (size * outward.abs()).length() / 2.0 + BLOCK_THICK / 2.0
			var centre: Vector3 = (
				outward * out + along * (from + to) / 2.0 + Vector3.UP * (low + high) / 2.0
			)
			_block(shell, centre, slab)
		var windows: Array = holes.get(side, [])
		if windows.is_empty():
			wall.call(-half, half, 0.0, size.y)
			continue
		inward -= outward * windows.size()
		var low: float = size.y
		var high: float = 0.0
		var spans: Array[Vector2] = []
		for box: AABB in windows:
			low = minf(low, box.position.y + FRAME)
			high = maxf(high, box.end.y - FRAME)
			spans.append(Vector2(box.position.dot(along) + FRAME, box.end.dot(along) - FRAME))
		spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
		wall.call(-half, half, 0.0, low)
		wall.call(-half, half, high, size.y)
		var from: float = -half
		for span: Vector2 in spans:
			wall.call(from, span.x, low, high)
			from = span.y
		wall.call(from, half, low, high)
	return inward.normalized() if inward != Vector3.ZERO else Vector3.ZERO


static func _hangs_flat(mesh: MeshInstance3D) -> bool:
	var box: AABB = mesh.transform * mesh.get_aabb()
	return box.position.y > 1.5 and minf(box.size.x, box.size.z) < 0.14


## Where sunlight goes when it comes in at windows that face `inward`: low
## enough to reach well into the room, and a little from one side.
static func sun_through(inward: Vector3) -> Vector3:
	var level: Vector3 = inward.rotated(Vector3.UP, deg_to_rad(SUN_ASIDE))
	return (
		(level * cos(deg_to_rad(SUN_HIGH)) + Vector3.DOWN * sin(deg_to_rad(SUN_HIGH))).normalized()
	)


static func _block(parent: Node3D, centre: Vector3, slab: Vector3) -> void:
	var shape: BoxMesh = BoxMesh.new()
	shape.size = slab
	var block: MeshInstance3D = MeshInstance3D.new()
	block.mesh = shape
	block.position = centre
	block.layers = SUN_ONLY
	block.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	parent.add_child(block)


## Lets daylight in at every window of a room's model: a beam from the window
## to the floor along the sun's direction, the bright patch it makes there,
## and dust drifting in it. A window is a piece named prop_<side>_window...
## With `patch` off the beam and the dust are all: in the bold look the sun
## itself lights the floor.
static func daylight(model: Node3D, sun_direction: Vector3, patch: bool = true) -> void:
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
		_beam(mesh, box, across, sun_direction, beam_look, speck, patch)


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
	speck: QuadMesh,
	with_patch: bool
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

	window.add_child(_dust(corners, landed, speck))
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bright: Color = Color(DAYLIGHT, 0.11 if with_patch else 0.2)
	var faint: Color = Color(DAYLIGHT, 0.0)
	for i: int in 4:
		var j: int = (i + 1) % 4
		_quad(tool, [corners[i], corners[j], landed[j], landed[i]], [bright, bright, faint, faint])
	if with_patch:
		var patch: Color = Color(DAYLIGHT, 0.2)
		_quad(tool, landed, [patch, patch, patch, patch])
	var beam: MeshInstance3D = MeshInstance3D.new()
	beam.name = "daylight"
	beam.mesh = tool.commit()
	beam.material_override = look
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	window.add_child(beam)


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
