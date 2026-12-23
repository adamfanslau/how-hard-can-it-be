// The small lights on a rack's blades: dark while the machine is off,
// flickering green in waves while it runs. The richer look only (RoomLife);
// Machine sets `running`.
shader_type spatial;
render_mode unshaded;

uniform vec3 off : source_color = vec3(0.29, 0.31, 0.37);
uniform vec3 on : source_color = vec3(0.36, 0.89, 0.54);
uniform float running = 0.0;

varying vec3 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	// Slow enough across the rack that one light is one brightness.
	float wave = sin(place.x * 70.0 + place.y * 31.0 + TIME * 5.0)
			* sin(place.y * 53.0 + place.x * 17.0 - TIME * 3.1);
	float lit = smoothstep(-0.25, 0.15, wave);
	ALBEDO = mix(off, on * 1.6, running * lit);
}
