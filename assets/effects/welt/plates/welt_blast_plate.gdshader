shader_type spatial;
// The blow of Welt's ultimate, from the first picture of the contact. The picture is black and a white burst with sharp
// spikes stands at the enemy; it turns magenta and breaks into torn shards; the shards become thin red-pink lightning;
// black ribbons hang in the air and crumble; blue-violet crystals stay at the enemy. He stands dark in front of all of it.
// For the first third of a second the plate redraws the whole picture, after that it only adds to it.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled, blend_premul_alpha;

#include "welt_plate.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_picture : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec4 magenta : source_color = vec4(1.0, 0.05, 0.85, 1.0);
uniform vec4 red : source_color = vec4(1.0, 0.05, 0.22, 1.0);
uniform vec4 crystal : source_color = vec4(0.28, 0.2, 1.0, 1.0);
uniform vec2 source_at = vec2(0.66, 0.3); // where the camera shows the enemy
uniform vec2 him_at = vec2(0.36, 0.5); // where the camera shows him
uniform float near_metres = 3.4; // what stands nearer than this is him
uniform float out_at = 0.66; // the shot ends in black, like a blink: he walks home and the camera leaves under it
uniform float back_at = 1.2;
uniform float seconds = 1.45;

// 1 = this place of the picture shows him, 0 = arena, enemy or ground.
float him(vec2 uv, mat4 from_screen, mat4 to_world) {
	vec4 v = from_screen * vec4(uv * 2.0 - 1.0, texture(depth_picture, uv).r, 1.0);
	v.xyz /= v.w;
	float up = (to_world * vec4(v.xyz, 1.0)).y;
	return step(-v.z, near_metres) * step(0.06, up);
}

// A long thin kite from `from` to `to` metres along the direction `ang`. 1 inside, soft edge `soft`.
float kite(vec2 rel, float ang, float from, float to, float wide, float soft) {
	vec2 d = vec2(cos(ang), sin(ang));
	float u = dot(rel, d);
	float v = abs(dot(rel, vec2(-d.y, d.x)));
	float s = (u - from) / (to - from);
	float w = wide * min(s / 0.28, (1.0 - s) / 0.72);
	return smoothstep(w + soft, w - soft, v) * step(0.0, s) * step(s, 1.0) * step(0.0, w);
}

// A black ribbon along the curve from a to b, bent sideways by `bow`; `gone` 0..1 eats it to pieces.
float ribbon(vec2 p, vec2 a, vec2 b, float bow, float wide, float seed, float gone, float t) {
	vec2 d = b - a;
	float len = length(d);
	d /= len;
	float s = dot(p - a, d) / len;
	float v = dot(p - a, vec2(-d.y, d.x));
	v -= bow * sin(s * PI) + 0.022 * sin(s * 8.0 + seed + t * 3.0) + 0.008 * sin(s * 21.0 + seed * 2.0);
	float w = wide * smoothstep(0.0, 0.25, s) * smoothstep(1.0, 0.55, s) * (0.65 + 0.7 * noise2(vec2(s * 7.0, seed)));
	float bits = noise2(vec2(s * 15.0 + seed, v * 24.0 + seed));
	return smoothstep(w, w * 0.65, abs(v)) * step(0.0, s) * step(s, 1.0) * smoothstep(gone - 0.06, gone, bits);
}

void fragment() {
	float aspect = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	vec2 p = vec2((SCREEN_UV.x - 0.5) * aspect, SCREEN_UV.y - 0.5);
	vec2 source = place(source_at.x, source_at.y, aspect);
	vec2 rel = p - source;
	float r = length(rel);
	float t = age;
	float me = him(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	vec3 seen = texture(screen, SCREEN_UV).rgb;
	float bright = dot(seen, vec3(0.3, 0.5, 0.2));

	float white = 1.0 - smoothstep(0.06, 0.064, t); // the first pictures
	float hot = smoothstep(0.06, 0.064, t); // from then on: magenta
	float whole = 1.0 - smoothstep(0.2, 0.4, t); // the plate stands for the whole picture

	// --- the picture behind: black, then ground and ruins in magenta light, then in fading red
	vec3 tone = mix(magenta.rgb, red.rgb, smoothstep(0.16, 0.3, t));
	vec3 lit_ground = tone * (0.1 + 1.5 * bright) * (0.35 + 1.5 * exp(-r / 0.55)) + tone * 0.9 * exp(-r / 0.2);
	vec3 base = mix(seen * 0.02, lit_ground, hot);
	base = mix(base, seen, smoothstep(0.2, 0.38, t));

	// --- light in front of the arena, behind him
	vec3 light = vec3(0.0);
	float grown = 1.0 + 2.2 * min(t, 0.08);
	float blob_r = r * (1.0 + 0.22 * noise2(rel / max(r, 0.001) * 2.6 + 4.0));
	float burst = smoothstep(0.42 * grown, 0.25 * grown, blob_r);
	float spikes = 0.0;
	for (int i = 0; i < 9; i++) { // sharp ones downward and to the sides, two long beams to the left
		float fi = float(i);
		float ang = 0.25 + fi * 0.34 + (hash1(fi + 3.0) - 0.5) * 0.2;
		float reach = (0.42 + 0.3 * hash1(fi + 11.0)) * grown;
		if (i == 7) { ang = PI - 0.2; reach = 1.25; }
		if (i == 8) { ang = PI + 0.2; reach = 1.35; }
		vec2 d = vec2(cos(ang), sin(ang));
		float u = dot(rel, d);
		float v = abs(dot(rel, vec2(-d.y, d.x)));
		float w = (i > 6 ? 0.075 : 0.085) * (1.0 - u / reach);
		spikes = max(spikes, smoothstep(w + 0.004, w - 0.004, v) * step(0.0, u) * step(0.0, w));
	}
	light += vec3(1.0, 0.98, 1.0) * max(burst, spikes) * 4.0 * white;
	light += vec3(0.8, 0.7, 0.8) * exp(-max(r - 0.3, 0.0) / 0.09) * 0.5 * white;

	// Torn shards round a white-hot middle; they get thinner and longer and end as lightning.
	float thin = smoothstep(0.09, 0.22, t);
	float shards = 0.0;
	float shard_edge = 0.0;
	float turn = floor(t * 30.0);
	for (int i = 0; i < 20; i++) {
		float fi = float(i);
		float ang = (fi + 0.8 * hash1(fi + turn * 3.0)) / 20.0 * TAU;
		float from = 0.05 + 0.27 * hash1(fi + 20.0 + turn) + 0.18 * thin * hash1(fi + 5.0);
		float to = from + 0.1 + 0.4 * pow(hash1(fi + 31.0 + turn), 1.6);
		float wide = mix(0.052, 0.0035, thin) * (0.4 + hash1(fi + 47.0));
		shards = max(shards, kite(rel, ang, from, to, wide, mix(0.012, 0.0025, thin)));
		shard_edge = max(shard_edge, kite(rel, ang, from - 0.02, to + 0.04, wide * 1.7 + 0.006, 0.012));
	}
	float shard_life = hot * smoothstep(0.34, 0.2, t);
	light += mix(magenta.rgb, vec3(1.0, 0.86, 1.0), 0.82) * shards * 3.6 * shard_life;
	light += magenta.rgb * shard_edge * 1.0 * shard_life;
	light += vec3(1.0, 0.8, 1.0) * smoothstep(0.24, 0.07, blob_r * (1.0 + 2.2 * smoothstep(0.07, 0.22, t))) * 4.0 * hot * smoothstep(0.28, 0.14, t);

	// Lightning, a new set every second picture: red-pink lines out of the enemy, over the whole width.
	float set_ = floor(t * 15.0);
	float life = smoothstep(0.1, 0.17, t) * smoothstep(0.52, 0.32, t);
	if (life > 0.0) {
		for (int i = 0; i < 9; i++) {
			float fi = float(i);
			float way = (fi + 0.7 * hash1(fi * 3.0 + set_ * 1.7)) / 9.0 * TAU;
			vec2 to = vec2(cos(way) * 1.15, sin(way) * 0.62) * (0.55 + 0.6 * hash1(fi + set_));
			vec2 b = bolt(rel, vec2(0.0), to, fi * 9.0 + set_ * 5.0, 0.13);
			vec3 own = mix(red.rgb, magenta.rgb, step(0.55, hash1(fi + set_ * 2.0)));
			light += (mix(own, vec3(1.0), 0.6) * line(b.x, 0.0034 * (1.25 - b.y)) * 5.0 + own * exp(-b.x / 0.013) * 0.8) * life;
		}
	}
	// One heavy bolt runs along the line and jumps past him, twice.
	float heavy = smoothstep(0.26, 0.29, t) * smoothstep(0.47, 0.41, t);
	if (heavy > 0.0) {
		vec2 b = bolt(p, place(-0.03, 0.4, aspect), source + vec2(-0.02, 0.05), 3.0 + floor(t * 12.0) * 4.0, 0.42);
		light += (vec3(1.0, 0.85, 0.95) * line(b.x, 0.0075) * 5.0 + mix(red.rgb, magenta.rgb, 0.5) * exp(-b.x / 0.03) * 1.1) * heavy;
	}
	float down = smoothstep(0.15, 0.18, t) * smoothstep(0.3, 0.25, t);
	vec2 bd = bolt(p, source + vec2(0.05, 0.02), place(1.0, 1.05, aspect), 40.0 + set_, 0.16);
	light += (vec3(1.0, 0.8, 1.0) * line(bd.x, 0.005) * 5.0 + magenta.rgb * exp(-bd.x / 0.02)) * down;

	// Crystals: ice-blue splinters that point up and out of the enemy.
	float stand = smoothstep(0.26, 0.33, t) * step(t, back_at);
	if (stand > 0.0) {
		vec2 foot = rel - vec2(0.0, 0.05);
		float ice = 0.0;
		float ice_edge = 0.0;
		for (int i = 0; i < 7; i++) {
			float fi = float(i);
			float ang = i > 4 ? 2.1 + 0.4 * (fi - 5.0) : -1.05 + (fi - 2.0) * 0.38 + (hash1(fi + 71.0) - 0.5) * 0.3; // five up to the right, two down to the left
			float to = (i > 4 ? 0.15 : 0.14 + 0.2 * hash1(fi + 83.0)) * (0.6 + 0.4 * stand);
			ice = max(ice, kite(foot, ang, -0.04, to, 0.017 + 0.016 * hash1(fi + 91.0), 0.0025) * (0.5 + 0.5 * hash1(fi + 60.0)));
			ice_edge = max(ice_edge, kite(foot, ang, -0.05, to + 0.02, 0.034, 0.012));
		}
		float shiver = 0.85 + 0.15 * sin(t * 50.0);
		light += (mix(crystal.rgb, vec3(1.0), 0.72) * ice * 2.4 + crystal.rgb * ice_edge * 0.9 + crystal.rgb * exp(-length(foot) / 0.1) * 0.55) * stand * shiver;
	}

	// --- black ribbons: one hangs right of the enemy, one behind him to the left, a short one at his shoulder
	float gone = smoothstep(0.5, 0.95, t);
	float there = smoothstep(0.08, 0.14, t);
	float fall = 0.12 * t * t;
	float black = ribbon(p, source + vec2(0.1, 0.08 + fall), source + vec2(0.24, 0.74 + fall), 0.05, 0.016, 2.0, gone, t);
	black = max(black, ribbon(p, place(him_at.x, 0.43 + fall, aspect), place(-0.04, 0.5 + fall, aspect), 0.07, 0.02, 5.0, gone, t));
	black = max(black, ribbon(p, place(him_at.x + 0.06, 0.38 + fall, aspect), source + vec2(-0.12, 0.13 + fall), 0.09, 0.017, 9.0, gone, t));
	black *= there;

	// --- him, in front of the light
	float near_blow = exp(-length(rel * vec2(1.0, 0.8)) / 0.3);
	vec3 body = seen * mix(0.03, 1.0, smoothstep(0.2, 0.36, t));
	body += tone * hot * smoothstep(0.34, 0.12, t) * (0.03 + 0.35 * near_blow);
	body += vec3(1.0, 0.95, 1.0) * near_blow * near_blow * 0.9 * white;

	vec3 col = base * whole + light;
	col = mix(col, vec3(0.012, 0.003, 0.012), black);
	float cover = max(whole, black);
	// The light may shine over his edge a little, but he is never lost in it.
	vec3 over_him = body * whole + light * 0.015 * hot;
	col = mix(col, over_him, me);
	cover = mix(cover, whole, me);
	float shut = smoothstep(out_at, out_at + 0.13, t) * smoothstep(seconds, back_at, t);
	col *= 1.0 - shut;
	cover = max(cover, shut);
	ALBEDO = col * gain;
	ALPHA = clamp(cover, 0.0, 1.0);
	PREMUL_ALPHA_FACTOR = 1.0;
}
