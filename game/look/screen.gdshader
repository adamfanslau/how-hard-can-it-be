// A screen that is on: its colour, breathing slightly, with a band of light
// that crosses it every few seconds. The richer look only (RoomLife).
shader_type spatial;
render_mode unshaded;

uniform vec3 colour : source_color = vec3(0.5, 0.84, 0.95);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float sweep = fract(world.y * 0.9 + (world.x + world.z) * 0.35 - TIME * 0.22);
	float band = smoothstep(0.0, 0.05, sweep) * (1.0 - smoothstep(0.05, 0.15, sweep));
	float breath = 0.97 + 0.03 * sin(TIME * 2.3);
	ALBEDO = colour * breath * 1.12 + vec3(band) * 0.2;
}
