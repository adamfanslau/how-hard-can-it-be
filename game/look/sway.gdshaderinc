// How far a point of a plant has moved in a draught. `foot` is where the
// plant stands; nothing moves below `still` metres above it (the pot).
uniform vec3 foot = vec3(0.0);
uniform float still = 0.3;

vec3 sway(vec3 point) {
	float up = max(point.y - foot.y - still, 0.0);
	float phase = foot.x * 1.7 + foot.z * 2.3 + point.y * 2.0;
	return vec3(sin(TIME * 1.1 + phase), 0.0, cos(TIME * 0.9 + phase * 1.3)) * 0.028 * up;
}
