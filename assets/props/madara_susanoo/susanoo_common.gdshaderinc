// Shared by every surface of Madara's Susanoo. Look only, no gameplay.
// build 0..1: it grows in (ribs, body, head, arms, blades). dissolve 0..1: it burns away from the floor upward.
// fade is the name the prop player uses for the same thing; the stronger of the two counts.
instance uniform float build : hint_range(0.0, 1.0) = 1.0;
instance uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
instance uniform float fade : hint_range(0.0, 1.0) = 0.0;

uniform float floor_y = 0.0;
uniform float full_height = 15.0;
// It has no legs: between these two heights (metres above the floor) it fades in from nothing.
uniform float ground_from = 0.1;
uniform float ground_to = 3.4;

float hash3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y),
		f.z);
}

float cloud(vec3 p) {
	return noise3(p) * 0.55 + noise3(p * 2.1 + 7.3) * 0.30 + noise3(p * 4.3 + 1.7) * 0.15;
}

// Colours are written as the light we send, not as the colour on screen: the arenas' tone mapping (AgX) pales a pure
// blue, so these have almost no green in them. A blue of (0.07, 0.02, 1.0) arrives as about (77, 94, 216).
float above_ground(float height) {
	return smoothstep(ground_from, ground_to, height);
}

float going() {
	return max(dissolve, fade);
}

// How far a point is from being cut away, by growing or by burning. Below 0: gone. Small: the bright burning edge.
float left_over(float birth, float height, vec3 rest, float gone) {
	if (build >= 1.0 && gone <= 0.0) {
		return 1.0;  // whole: no need to work out the noise
	}
	float rough = cloud(rest * 1.3);
	float grown = build * 1.12 - birth - (rough - 0.5) * 0.16;
	float up = clamp((height - floor_y) / full_height, 0.0, 1.0);
	float kept = up * 0.86 + rough * 0.14 - gone * 1.02 + 0.02;
	return min(build >= 1.0 ? 1.0 : grown, gone <= 0.0 ? 1.0 : kept);
}
