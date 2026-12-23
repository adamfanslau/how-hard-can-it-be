// The dark line round a plant that stirs: the plant's own shape, grown a
// little and drawn inside out, as ToonLook does it, moved as the leaves are.
shader_type spatial;
render_mode unshaded, cull_front;

#include "sway.gdshaderinc"

uniform vec3 colour : source_color = vec3(0.106, 0.141, 0.251);
uniform float grow = 0.012;

void vertex() {
	vec3 moved = sway(VERTEX);
	VERTEX += NORMAL * grow + moved;
}

void fragment() {
	ALBEDO = colour;
}
