class_name RoomLife
extends RefCounted
## What moves in a room that nobody is touching: screens that are on, the sky
## in the windows, plants stirring, a lamp that is lit. Part of the richer
## look (ToonLook.Level.LIFE); a level does not call this, ToonLook.dress_room
## does. Things are found by the names the room's generator gave them.

const SCREEN: Shader = preload("res://look/screen.gdshader")
const SKY: Shader = preload("res://look/sky_window.gdshader")
const LEAF: Shader = preload("res://look/leaf.gdshader")
const LEAF_LINE: Shader = preload("res://look/leaf_line.gdshader")
const ACTIVITY: Shader = preload("res://look/activity.gdshader")
const LAMPLIGHT: Color = Color("ffd9a0")
const SPILL: Color = Color("7dffc8")
## How many screens and signs light the room around them.
const GLOWS: int = 3
## How bright a running machine's light is in the room.
const SPILL_ENERGY: float = 2.6


static func liven(model: Node3D) -> void:
	if not _drawn():
		return
	var sky: ShaderMaterial = ShaderMaterial.new()
	sky.shader = SKY
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var name: String = String(mesh.name)
		var plant: bool = name.contains("plant")
		var foot: Vector3 = _foot(mesh.get_aabb())
		for surface: int in mesh.mesh.get_surface_count():
			var material: StandardMaterial3D = (
				mesh.mesh.surface_get_material(surface) as StandardMaterial3D
			)
			if material == null:
				continue
			var made_of: String = material.resource_name
			if made_of.begins_with("mat_screen_blue") and made_of.contains("_lit"):
				mesh.set_surface_override_material(surface, _screen(material.albedo_color))
			elif (
				name.contains("window")
				and made_of.begins_with("mat_glass_blue")
				and made_of.contains("_lit")
			):
				# Only a window looks out: glass between two rooms stays glass.
				mesh.set_surface_override_material(surface, sky)
			elif plant and made_of.begins_with("mat_plant_"):
				mesh.set_surface_override_material(surface, _leaf(material.albedo_color, foot))
		if plant:
			var line: ShaderMaterial = ShaderMaterial.new()
			line.shader = LEAF_LINE
			line.set_shader_parameter(&"colour", ToonLook.OUTLINE_COLOUR)
			line.set_shader_parameter(&"grow", ToonLook.OUTLINE_PROP)
			line.set_shader_parameter(&"foot", foot)
			mesh.material_overlay = line
		if name.contains("lamp"):
			mesh.add_child(_lamplight(mesh.get_aabb()))
	if ToonLook.level >= ToonLook.Level.BOLD:
		_glows(model)


## The small lights on a machine's model that show it is busy, as one material
## whose `running` the machine sets from 0 to 1. Null in the plainer looks, or
## for a model without such lights.
static func activity(model: Node3D) -> ShaderMaterial:
	if ToonLook.level < ToonLook.Level.LIFE or not _drawn():
		return null
	var result: ShaderMaterial = null
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for surface: int in mesh.mesh.get_surface_count():
			var material: Material = mesh.mesh.surface_get_material(surface)
			if material == null or material.resource_name != "mat_led_off":
				continue
			if result == null:
				result = ShaderMaterial.new()
				result.shader = ACTIVITY
			mesh.set_surface_override_material(surface, result)
	return result


## In the bold look the biggest things that are lit from inside, screens and
## signs, light what is near them in their own colour. Only a few, and
## without shadows: the renderer lets eight lights fall on one thing, and the
## floor is one thing.
static func _glows(model: Node3D) -> void:
	var found: Array[Array] = []
	for node: Node in model.get_children():
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh == null or not String(mesh.name).begins_with("prop_"):
			continue
		if String(mesh.name).contains("window") or String(mesh.name).contains("lamp"):
			continue
		for surface: int in mesh.mesh.get_surface_count():
			var material: StandardMaterial3D = (
				mesh.mesh.surface_get_material(surface) as StandardMaterial3D
			)
			if material == null:
				continue
			var made_of: String = material.resource_name
			var screen: bool = made_of.begins_with("mat_screen_") and made_of.contains("_lit")
			if screen or made_of.contains("_emit"):
				var box: AABB = mesh.transform * mesh.get_aabb()
				found.append([box.size.x * box.size.y + box.size.z * box.size.y, box, material])
				break
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for entry: Array in found.slice(0, GLOWS):
		var box: AABB = entry[1]
		var colour: Color = (entry[2] as StandardMaterial3D).albedo_color
		var middle: Vector3 = box.get_center()
		var inward: Vector3 = Vector3(-middle.x, 0.0, -middle.z).normalized()
		var light: OmniLight3D = OmniLight3D.new()
		light.name = "glow"
		light.light_color = Color.from_hsv(colour.h, minf(colour.s * 1.2, 0.85), 1.0)
		light.light_energy = 1.3
		light.omni_range = 3.0
		light.omni_attenuation = 1.3
		light.light_specular = 0.2
		light.position = middle + inward * 0.6
		model.add_child(light)


## The light a machine throws into the room while it runs, in the bold look:
## the machine sets its energy. Null in the plainer looks.
static func spill(model: Node3D, size: Vector3) -> OmniLight3D:
	if ToonLook.level < ToonLook.Level.BOLD:
		return null
	var light: OmniLight3D = OmniLight3D.new()
	light.name = "spill"
	light.light_color = SPILL
	light.light_energy = 0.0
	light.omni_range = maxf(size.x, size.y) * 2.2
	light.omni_attenuation = 1.2
	light.shadow_enabled = true
	light.shadow_blur = 2.0
	light.position = Vector3(0.0, size.y * 0.55, size.z / 2.0 + 0.9)
	model.add_child(light)
	return light


## False when nothing is drawn (a test run): the stand-in renderer there
## reports an error for every shader material it is asked to let go of.
static func _drawn() -> bool:
	return DisplayServer.get_name() != "headless"


static func _foot(box: AABB) -> Vector3:
	return Vector3(box.get_center().x, box.position.y, box.get_center().z)


static func _screen(colour: Color) -> ShaderMaterial:
	var result: ShaderMaterial = ShaderMaterial.new()
	result.shader = SCREEN
	result.set_shader_parameter(&"colour", colour)
	return result


static func _leaf(colour: Color, foot: Vector3) -> ShaderMaterial:
	var result: ShaderMaterial = ShaderMaterial.new()
	result.shader = LEAF
	result.set_shader_parameter(&"albedo", colour)
	result.set_shader_parameter(&"foot", foot)
	return result


## A small warm light where a lamp's shade is.
static func _lamplight(box: AABB) -> OmniLight3D:
	var light: OmniLight3D = OmniLight3D.new()
	light.name = "lamplight"
	light.light_color = LAMPLIGHT
	light.light_energy = 0.2
	light.omni_range = 1.1
	light.shadow_enabled = false
	if ToonLook.level >= ToonLook.Level.BOLD:
		light.light_energy = 1.6
		light.omni_range = 2.6
		light.omni_attenuation = 1.3
		light.shadow_enabled = true
		light.shadow_blur = 2.0
	light.position = Vector3(box.get_center().x, box.end.y - box.size.y * 0.3, box.get_center().z)
	return light
