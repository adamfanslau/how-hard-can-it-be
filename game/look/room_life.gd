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
## How bright a running machine's light is in the room.
const SPILL_ENERGY: float = 2.6


static func liven(model: Node3D) -> void:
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
			elif made_of.begins_with("mat_glass_blue") and made_of.contains("_lit"):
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


## The small lights on a machine's model that show it is busy, as one material
## whose `running` the machine sets from 0 to 1. Null in the plainer looks, or
## for a model without such lights.
static func activity(model: Node3D) -> ShaderMaterial:
	if ToonLook.level < ToonLook.Level.LIFE:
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
