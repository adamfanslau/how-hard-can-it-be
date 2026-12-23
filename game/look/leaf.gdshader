// A plant's leaves in the toon look, stirring a little. The richer look only
// (RoomLife). The line round them is leaf_line.gdshader, which moves the same.
shader_type spatial;
render_mode diffuse_toon, specular_disabled;

#include "sway.gdshaderinc"

uniform vec3 albedo : source_color = vec3(0.3, 0.69, 0.43);

void vertex() {
	VERTEX += sway(VERTEX);
}

void fragment() {
	ALBEDO = albedo;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
