extends Node3D
## Gate 1 style comparison: one room, three looks.
## Pick the look in the inspector, or on the command line with `-- --look=toon`.

enum Look { FLAT, TOON, SOFT }

const LOOK_NAMES: Dictionary = {"flat": Look.FLAT, "toon": Look.TOON, "soft": Look.SOFT}
const OUTLINE_COLOUR: Color = Color("1b2440")
const SKY: Color = Color("cfeaf5")

@export var look: Look = Look.FLAT
@export var swing_degrees: float = 9.0
@export var swing_seconds: float = 8.0

var _elapsed: float = 0.0
var _cyclers: Array[Dictionary] = []

@onready var _pivot: Node3D = $CameraPivot
@onready var _camera: Camera3D = $CameraPivot/Camera3D
@onready var _sun: DirectionalLight3D = $Sun
@onready var _world: WorldEnvironment = $WorldEnvironment


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--look="):
			look = LOOK_NAMES.get(argument.trim_prefix("--look="), look)
	_camera.look_at(_pivot.global_position)
	$HeroMan.rotation_degrees.y = -14.0
	$HeroWoman.rotation_degrees.y = 20.0
	_apply_look()
	_start_clips($HeroMan, ["Shrug", "Idle"])
	_start_clips($HeroWoman, ["Idle", "Wave"])


func _process(delta: float) -> void:
	_elapsed += delta
	_pivot.rotation_degrees.y = sin(_elapsed / swing_seconds * TAU) * swing_degrees


func _apply_look() -> void:
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_sun.shadow_enabled = true
	match look:
		Look.FLAT:
			# Graphic and bright: colour does the work, shading barely shows.
			environment.ambient_light_color = Color.WHITE
			environment.ambient_light_energy = 0.9
			_sun.light_energy = 0.5
			_sun.shadow_opacity = 0.4
			_sun.shadow_blur = 2.0
		Look.TOON:
			# Cel shading: two tones per colour and a dark line round every object.
			environment.ambient_light_color = Color.WHITE
			environment.ambient_light_energy = 0.55
			_sun.light_energy = 0.72
			_sun.shadow_opacity = 0.55
			_sun.shadow_blur = 0.6
		Look.SOFT:
			# Leaning realistic: real materials, soft shadows, glowing screens.
			environment.ambient_light_color = Color("c9d9f0")
			environment.ambient_light_energy = 0.36
			environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
			environment.tonemap_white = 2.2
			environment.adjustment_enabled = true
			environment.adjustment_saturation = 1.18
			environment.glow_enabled = true
			environment.glow_intensity = 0.55
			environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
			environment.glow_hdr_threshold = 1.15
			environment.ssao_enabled = true
			environment.ssao_intensity = 2.2
			environment.ssil_enabled = true
			_sun.light_color = Color("fff1dc")
			_sun.light_energy = 1.05
			_sun.shadow_opacity = 0.85
			_sun.shadow_blur = 2.4
			_add_lamp(Vector3(1.4, 1.5, -1.3), Color("7fe6dc"), 1.1, 4.5)
			_add_lamp(Vector3(-2.3, 1.6, -0.6), Color("ffd9a8"), 0.9, 4.0)
	_world.environment = environment

	var seen: Dictionary = {}
	for mesh_instance: MeshInstance3D in _mesh_instances(self):
		var owner_name: String = _top_name(mesh_instance)
		var is_shell: bool = owner_name.begins_with("shell_")
		for surface: int in mesh_instance.mesh.get_surface_count():
			var material: StandardMaterial3D = (
				mesh_instance.mesh.surface_get_material(surface) as StandardMaterial3D
			)
			if material and not seen.has(material):
				seen[material] = true
				_restyle(material)
		if look == Look.TOON and not is_shell:
			mesh_instance.material_overlay = _outline(
				0.009 if owner_name.begins_with("Hero") else 0.012
			)


func _restyle(material: StandardMaterial3D) -> void:
	match look:
		Look.FLAT:
			material.metallic = 0.0
			material.roughness = 1.0
			material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			material.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		Look.TOON:
			material.metallic = 0.0
			material.roughness = 1.0
			material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			material.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		Look.SOFT:
			pass  # keep the materials as authored: metal racks, glossy glass


func _outline(width: float) -> StandardMaterial3D:
	var outline: StandardMaterial3D = StandardMaterial3D.new()
	outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outline.albedo_color = OUTLINE_COLOUR
	outline.cull_mode = BaseMaterial3D.CULL_FRONT
	outline.grow = true
	outline.grow_amount = width
	return outline


func _add_lamp(at: Vector3, colour: Color, energy: float, reach: float) -> void:
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_color = colour
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.position = at
	add_child(lamp)


func _start_clips(hero: Node, clips: Array[String]) -> void:
	var player: AnimationPlayer = _find_player(hero)
	if player == null:
		return
	var cycler: Dictionary = {"player": player, "clips": clips, "index": 0}
	_cyclers.append(cycler)
	player.animation_finished.connect(_on_clip_finished.bind(cycler))
	player.play(clips[0], 0.25)


func _on_clip_finished(_clip: StringName, cycler: Dictionary) -> void:
	cycler.index = (cycler.index + 1) % cycler.clips.size()
	cycler.player.play(cycler.clips[cycler.index], 0.25)


func _mesh_instances(node: Node) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for child: Node in node.get_children():
		if child is MeshInstance3D:
			found.append(child)
		found.append_array(_mesh_instances(child))
	return found


## Name that identifies what a mesh belongs to: the prop inside the room model
## (shell_floor, prop_rack_1 …) or the hero node (HeroMan, HeroWoman).
func _top_name(node: Node) -> String:
	var current: Node = node
	while current.get_parent() != self:
		if current.get_parent() == $Room:
			return current.name
		current = current.get_parent()
	return current.name


func _find_player(node: Node) -> AnimationPlayer:
	for child: Node in node.get_children():
		if child is AnimationPlayer:
			return child
		var found: AnimationPlayer = _find_player(child)
		if found:
			return found
	return null
