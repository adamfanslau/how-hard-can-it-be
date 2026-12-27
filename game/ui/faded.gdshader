// A picture of somewhere that is not open yet: grey and washed out.
shader_type canvas_item;

// 0 leaves the picture as it is, 1 fades it all the way.
uniform float amount : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec4 colour = texture(TEXTURE, UV);
	float grey = dot(colour.rgb, vec3(0.299, 0.587, 0.114));
	vec3 pale = mix(vec3(grey), vec3(1.0), 0.55);
	COLOR = vec4(mix(colour.rgb, pale, amount), colour.a);
}
