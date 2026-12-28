shader_type spatial;
render_mode unshaded, fog_disabled, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// The flat ring of air and dust that races out from where a meteor of Madara lands: a broad soft white band,
// thinner dust behind it and streaks that point away from the middle. Laid on a flat square; the square grows.

uniform vec3 light_tone : source_color = vec3(0.96, 0.97, 1.0);
uniform vec3 shade_tone : source_color = vec3(0.62, 0.64, 0.68);
uniform float band = 0.17;          // how broad the white band is, as a share of the ring
uniform float trail = 0.45;         // how far the dust reaches back from the edge, as a share of the ring

// Whole-number maths on purpose: with sin() the graphics card rounds the same corner differently in two places, and the
// clouds fall apart into squares.
float hash(vec2 p) {
	uvec2 n = uvec2(ivec2(round(p)));
	uint h = (n.x * 1597334677u) ^ (n.y * 3812015801u);
	h = (h ^ (h >> 15u)) * 2246822519u;
	h = (h ^ (h >> 13u)) * 3266489917u;
	h ^= h >> 16u;
	return float(h >> 8u) / 16777215.0;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float r = length(at);
	vec2 way = at / max(r, 0.001);
	float ragged = (noise(way * 7.0) - 0.5) * 0.12 + (noise(way * 23.0) - 0.5) * 0.07;
	float edge = 0.9 + ragged * 0.5;
	float back = edge - trail * (0.6 + 0.8 * noise(way * 13.0 + 4.0));
	float white = smoothstep(edge - band, edge - band * 0.45, r) * (1.0 - smoothstep(edge - 0.035, edge + 0.035, r));
	float body = smoothstep(back, edge - band * 0.5, r) * (1.0 - smoothstep(edge - 0.035, edge + 0.035, r));
	float streak = noise(way * 46.0) * 0.6 + noise(vec2(r * 9.0, way.x * 11.0 + way.y * 7.0)) * 0.4;
	float bright = max(white, 0.7 * smoothstep(0.45, 0.65, streak));
	ALBEDO = mix(shade_tone, light_tone, bright);
	ALPHA = clamp(max(white, body * (0.25 + 0.35 * bright)), 0.0, 1.0);
}
