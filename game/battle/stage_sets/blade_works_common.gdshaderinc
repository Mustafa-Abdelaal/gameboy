// Shared by the shaders of the sword wasteland (content/presentation/stage_sets/unlimited_blade_works.tscn). The script on
// its root (blade_works.gd) hands every part the same numbers. Colours are linear, metres are the set's own.
instance uniform float opened : instance_index(0) = 1.0;  // 0 nothing there yet, 1 it all stands
instance uniform vec3 haze_color : instance_index(1) = vec3(1.0, 0.5, 0.2);   // the sky at the horizon, and what far things fade into
instance uniform vec3 middle_color : instance_index(2) = vec3(0.4, 0.2, 0.2);
instance uniform vec3 top_color : instance_index(3) = vec3(0.05, 0.05, 0.15);
instance uniform vec3 sun_color : instance_index(4) = vec3(1.0, 0.8, 0.6);    // what the light adds
instance uniform vec3 shade_color : instance_index(5) = vec3(0.3, 0.25, 0.35); // what a shaded side keeps
instance uniform vec3 fire_color : instance_index(6) = vec3(3.0, 0.9, 0.15);
instance uniform vec4 air : instance_index(7) = vec4(15.0, 90.0, 0.8, 0.0);   // haze: from, to (metres), most; smoke 0 to 1

const vec3 SUN_WAY = vec3(0.42, 0.1, -0.9);  // where the horizon is brightest
const float SWAP = 0.44;  // at this share the light hides the picture and the arena is exchanged (hides_arena_from)

float bw_hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float bw_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(bw_hash(i), bw_hash(i + vec2(1.0, 0.0)), f.x), mix(bw_hash(i + vec2(0.0, 1.0)), bw_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// The same, but the pattern closes round a circle: x wraps after `period` cells.
float bw_round_noise(vec2 p, float period) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	float a = mod(i.x, period);
	float b = mod(i.x + 1.0, period);
	return mix(mix(bw_hash(vec2(a, i.y)), bw_hash(vec2(b, i.y)), f.x), mix(bw_hash(vec2(a, i.y + 1.0)), bw_hash(vec2(b, i.y + 1.0)), f.x), f.y);
}

// How far the ring of fire has run.
float ring_metres(float share) {
	return 1.5 + 75.0 * pow(clamp(share / 0.85, 0.0, 1.0), 1.7);
}

// How strongly the light fills the picture while the world is exchanged.
float light_share(float share) {
	return smoothstep(0.2, 0.42, share) * (1.0 - smoothstep(0.47, 0.8, share));
}

vec3 sky_color(vec3 way) {
	float h = max(way.y, 0.0);
	vec3 color = mix(haze_color, middle_color, smoothstep(0.0, 0.3, h));
	color = mix(color, top_color, smoothstep(0.2, 0.75, h));
	float near = max(dot(way, normalize(SUN_WAY)), 0.0);
	color += haze_color * (pow(near, 6.0) * 0.45 + pow(near, 60.0) * 0.8);
	return color * mix(0.72, 1.0, near);
}

// `color` in the direction `at` (from the camera or from the middle of the set) as it looks through the air from the camera, `metres` away.
vec3 through_air(vec3 color, vec3 at, float metres) {
	float share = smoothstep(air.x, air.y, metres) * air.z;
	return mix(color, sky_color(normalize(vec3(at.x, 1.0, at.z))), share);
}
