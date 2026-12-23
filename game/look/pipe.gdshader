shader_type spatial;
render_mode specular_disabled;
// A pipe that shows what is in it: grey while dry, and bands of colour
// moving from the source to the target while it flows. Pipe
// (mechanics/pipe.gd) sets the uniforms; `span` is where along the whole
// pipe this piece starts, and how long it is, in metres.

uniform float flow = 0.0;
uniform vec3 dry : source_color = vec3(0.36, 0.39, 0.47);
uniform vec3 wet : source_color = vec3(0.25, 0.56, 0.84);
uniform vec3 band : source_color = vec3(0.5, 0.84, 0.95);
instance uniform vec2 span = vec2(0.0, 1.0);

varying float along;

void vertex() {
	along = span.x + (VERTEX.y + 0.5) * span.y;
}

void fragment() {
	float bands = step(0.5, fract(along * 2.2 - TIME * 1.5));
	vec3 running = mix(wet, band, bands);
	ALBEDO = mix(dry, running, flow);
	EMISSION = running * flow * 0.3;
	ROUGHNESS = 0.7;
}
