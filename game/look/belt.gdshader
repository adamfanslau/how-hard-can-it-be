shader_type spatial;
render_mode diffuse_toon, specular_disabled;
// The moving surface of a conveyor: chevrons that point the way it runs and
// travel with it. Conveyor (mechanics/conveyor.gd) sets the uniforms.

uniform float length_m = 3.0;
// How far the belt has run, in metres, and which way: 1 or -1 along x.
uniform float travel = 0.0;
uniform float way = 1.0;
// 0 while it stands, 1 while it runs: the chevrons light up.
uniform float running = 0.0;
uniform vec3 belt_colour : source_color = vec3(0.18, 0.2, 0.27);
uniform vec3 mark_colour : source_color = vec3(0.97, 0.79, 0.28);

void fragment() {
	float along = (UV.x - 0.5) * length_m * way;
	float across = abs(UV.y - 0.5);
	float stripe = fract((along - travel) * 1.25 + across * 1.3);
	float mark = step(0.7, stripe) * step(across, 0.4);
	vec3 resting = mix(belt_colour, mark_colour, 0.4);
	ALBEDO = mix(belt_colour, mix(resting, mark_colour, running), mark);
	EMISSION = mark_colour * mark * running * 0.25;
	ROUGHNESS = 1.0;
}
