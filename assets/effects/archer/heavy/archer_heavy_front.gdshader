shader_type spatial;
// Over everything, for a few pictures each: the white-blue burst of the release, wind lines while the shot throws him
// back and while we ride along, and the ink picture (white, black splash, coloured edges) between pierce and blast.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

#include "archer_heavy_shared.gdshaderinc"

uniform vec4 frost : source_color = vec4(0.45, 0.8, 1.0, 1.0);
uniform float release_at = 1.95;
uniform float ride_at = 2.37;
uniform float pierce_at = 2.78;
uniform float ink_at = 3.0;
uniform float blast_at = 3.08;
uniform vec2 throat = vec2(0.3, 0.42); // where the wind lines of the recoil come from

varying flat vec2 enemy_at;

void vertex() {
	vec4 e = PROJECTION_MATRIX * VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + vec3(0.0, 1.1, 0.0), 1.0);
	enemy_at = e.w > 0.1 ? clamp(vec2(e.x, -e.y) / e.w * 0.5 + 0.5, vec2(-0.2), vec2(1.2)) : vec2(0.6, 0.45);
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float ink(vec2 p) {
	float r = length(p);
	vec2 dir = p / max(r, 0.0001);
	float edge = 0.17 + 0.2 * fbm(dir * 3.0 + 1.7) * (0.6 + 0.8 * abs(dir.x)) + 0.14 * step(0.62, noise2(dir * 21.0));
	float blot = step(r, edge);
	float cap = step(length((p + vec2(0.02, 0.27)) * vec2(0.62, 1.7) + 0.05 * fbm(p * 14.0)), 0.21);
	float ground = step(abs(p.y - 0.2 - 0.05 * p.x), 0.03 * fbm(vec2(p.x * 9.0, 2.0)) + 0.012 * step(abs(p.x), 0.9));
	return max(max(blot, cap), ground);
}

float lines(vec2 p, float seed, float dense) {
	float a = atan(p.y, p.x);
	float cell = a * dense;
	float n = hash2(vec2(floor(cell), seed));
	float thin = smoothstep(0.5, 0.1, abs(fract(cell) - 0.5) / (0.15 + 0.5 * n));
	float r = length(p);
	return step(0.62, n) * thin * smoothstep(0.24, 0.75, r + n * 0.2);
}

void fragment() {
	float aspect = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	vec2 uv = vec2(SCREEN_UV.x, SCREEN_UV.y);
	vec2 wide = vec2(aspect, 1.0);
	vec3 col = frost.rgb;
	float alpha = 0.0;

	float t = age - release_at;
	float pop = step(0.0, t) * step(t, 0.05);
	float thrown = step(0.0, t) * step(age, ride_at) * exp(-max(t, 0.0) / 0.22);
	float ride = step(ride_at, age) * step(age, pierce_at) * 0.55;
	vec2 from = mix(throat, enemy_at, step(ride_at, age));
	float wind = lines((uv - from) * wide, floor(age * 24.0), 26.0);
	alpha = wind * max(thrown, ride) * 0.75;
	col = mix(col * 1.6, vec3(1.7), wind * thrown);
	float bloom = exp(-length((uv - throat) * wide) * 1.7);
	col = mix(col, mix(frost.rgb * 1.8, vec3(2.6), bloom), pop);
	alpha = max(alpha, pop * (0.35 + 0.65 * bloom));

	if (age >= ink_at && age < blast_at) {
		vec2 p = (uv - enemy_at) * wide;
		float part = 0.008;
		vec3 paper = vec3(1.0 - ink(p + vec2(part, 0.0)), 1.0 - ink(p), 1.0 - ink(p - vec2(part, part)));
		float a = atan(p.y, p.x) * 34.0;
		float ray = step(0.8, hash2(vec2(floor(a), 4.0))) * step(abs(fract(a) - 0.5), 0.14) * step(0.3, length(p));
		paper *= 1.0 - ray * vec3(1.0, 0.72, 0.15);
		col = paper * 1.25;
		alpha = 1.0;
	}
	ALBEDO = col;
	ALPHA = alpha;
}
