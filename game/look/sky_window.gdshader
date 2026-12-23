// What is seen through a window from indoors: sky, clouds drifting, and the
// roofs across the street. It is painted on the pane, but shifts with where
// the camera is, as something far away does. The richer look only (RoomLife).
shader_type spatial;
render_mode unshaded;

uniform vec3 sky_high : source_color = vec3(0.49, 0.78, 0.96);
uniform vec3 sky_low : source_color = vec3(0.81, 0.93, 0.98);
uniform vec3 cloud : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 roofs_a : source_color = vec3(0.72, 0.67, 0.92);
uniform vec3 roofs_b : source_color = vec3(0.33, 0.82, 0.78);
uniform vec3 roofs_c : source_color = vec3(0.95, 0.44, 0.36);
uniform float sill = 1.3;

varying vec3 world;
varying vec3 facing;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(cell.x + cell.y * 57.0);
	float b = hash(cell.x + 1.0 + cell.y * 57.0);
	float c = hash(cell.x + (cell.y + 1.0) * 57.0);
	float d = hash(cell.x + 1.0 + (cell.y + 1.0) * 57.0);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 look = normalize(world - CAMERA_POSITION_WORLD);
	vec3 side = abs(n.y) > 0.9 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), n));
	// Far away: it shifts with where you look from, not only with where on
	// the pane. `sill` is roughly where a window's lower edge is.
	float u = dot(world, side) * 0.45 + dot(look, side) * 0.5;
	float v = (world.y - sill) * 0.45 - look.y * 0.3;

	vec3 result = mix(sky_low, sky_high, clamp(v * 2.2, 0.0, 1.0));

	float puff = noise(vec2(u * 3.2 + TIME * 0.03, v * 9.0)) * 0.65
			+ noise(vec2(u * 7.0 + TIME * 0.045, v * 20.0)) * 0.35;
	result = mix(result, cloud, smoothstep(0.6, 0.64, puff) * step(0.16, v) * 0.95);

	// Roofs along the bottom, each its own height and colour.
	float block = floor(u * 5.0);
	float roof = 0.05 + hash(block) * 0.12;
	float pick = hash(block + 7.0);
	vec3 paint = pick < 0.34 ? roofs_a : (pick < 0.67 ? roofs_b : roofs_c);
	paint = mix(paint, sky_low, 0.4);
	float gap = step(0.05, fract(u * 5.0));
	result = mix(result, paint, step(v, roof) * gap);

	ALBEDO = result * 1.04;
}
