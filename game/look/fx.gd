class_name Fx
extends RefCounted
## Small one-shot effects that parts set off beside their sounds: sparks,
## steam, dust and a ring that spreads on the floor. Each adds itself to
## `host` at `at` (in the host's own space), plays once and frees itself. In
## the bold look sparks and rings are brighter than white, so they glow.
##
## A part asks for one only when `Sfx.settled()`: like a sound, an effect
## must not go off while a level is still putting its parts in their
## starting states.

const SPRITES: String = "res://assets/sprites/particles/%s.svg"
const GLOW: float = 1.8


## A burst of little stars: something has connected or switched on.
static func sparks(
	host: Node3D, at: Vector3, colour: Color = Color.WHITE, count: int = 10, reach: float = 1.0
) -> CPUParticles3D:
	var burst: CPUParticles3D = _burst(host, at, "spark", 0.22, _bright(colour))
	burst.amount = count
	burst.lifetime = 0.55
	burst.explosiveness = 0.96
	burst.direction = Vector3.UP
	burst.spread = 75.0
	burst.gravity = Vector3(0.0, -6.5, 0.0)
	burst.initial_velocity_min = 1.3 * reach
	burst.initial_velocity_max = 3.0 * reach
	burst.scale_amount_min = 0.55
	burst.scale_amount_max = 1.1
	burst.angle_min = -40.0
	burst.angle_max = 40.0
	burst.scale_amount_curve = _shrinking()
	burst.emitting = true
	return burst


## Puffs that rise and thin out: a cough, or a machine letting off steam.
static func steam(host: Node3D, at: Vector3, count: int = 9, size: float = 0.5) -> CPUParticles3D:
	var cloud: CPUParticles3D = _burst(host, at, "puff", size, Color.WHITE)
	cloud.amount = count
	cloud.lifetime = 1.1
	cloud.explosiveness = 0.7
	cloud.direction = Vector3.UP
	cloud.spread = 28.0
	cloud.gravity = Vector3(0.0, 0.5, 0.0)
	cloud.initial_velocity_min = 0.5
	cloud.initial_velocity_max = 1.1
	cloud.scale_amount_min = 0.5
	cloud.scale_amount_max = 0.9
	cloud.color_ramp = _fading(0.95)
	cloud.emitting = true
	return cloud


## Low puffs that spread along the floor: something heavy moved.
static func dust(host: Node3D, at: Vector3, count: int = 5, width: float = 0.4) -> CPUParticles3D:
	var cloud: CPUParticles3D = _burst(host, at, "puff", 0.26, Color(1.0, 1.0, 1.0, 0.8))
	cloud.amount = count
	cloud.lifetime = 0.6
	cloud.explosiveness = 0.85
	cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	cloud.emission_box_extents = Vector3(width, 0.02, width)
	cloud.direction = Vector3.UP
	cloud.spread = 80.0
	cloud.gravity = Vector3(0.0, 0.3, 0.0)
	cloud.initial_velocity_min = 0.2
	cloud.initial_velocity_max = 0.6
	cloud.scale_amount_min = 0.5
	cloud.scale_amount_max = 1.0
	cloud.color_ramp = _fading(0.8)
	cloud.emitting = true
	return cloud


## A flat ring that spreads to `radius` and fades: something was pressed.
static func ring(host: Node3D, at: Vector3, colour: Color, radius: float = 0.6) -> MeshInstance3D:
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.86
	torus.outer_radius = 1.0
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = _bright(colour)
	torus.material = paint
	var result: MeshInstance3D = MeshInstance3D.new()
	result.mesh = torus
	result.position = at
	result.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	result.scale = Vector3(radius * 0.3, 0.02, radius * 0.3)
	host.add_child(result)
	var gone: Color = paint.albedo_color
	gone.a = 0.0
	var spread: Tween = result.create_tween().set_parallel()
	spread.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	spread.tween_property(result, "scale", Vector3(radius, 0.02, radius), 0.45)
	spread.tween_property(paint, "albedo_color", gone, 0.45)
	spread.chain().tween_callback(result.queue_free)
	return result


## Brighter than itself in the bold look, so that the glow catches it.
static func _bright(colour: Color) -> Color:
	if ToonLook.level < ToonLook.Level.BOLD:
		return colour
	return Color(colour.r * GLOW, colour.g * GLOW, colour.b * GLOW, colour.a)


static func _burst(
	host: Node3D, at: Vector3, sprite: String, size: float, colour: Color
) -> CPUParticles3D:
	var burst: CPUParticles3D = CPUParticles3D.new()
	burst.one_shot = true
	burst.emitting = false
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(size, size)
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.albedo_texture = load(SPRITES % sprite)
	look.albedo_color = colour
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.vertex_color_use_as_albedo = true
	quad.material = look
	burst.mesh = quad
	burst.position = at
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(burst)
	burst.finished.connect(burst.queue_free)
	return burst


static func _fading(from: float) -> Gradient:
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color(1.0, 1.0, 1.0, from))
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	return fade


static func _shrinking() -> Curve:
	var curve: Curve = Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(0.6, 0.8))
	curve.add_point(Vector2(1.0, 0.0))
	return curve
