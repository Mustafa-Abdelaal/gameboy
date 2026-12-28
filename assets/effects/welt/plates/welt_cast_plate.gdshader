shader_type spatial;
// Lightning of the casting shot: a few long, thin, jagged magenta lines that run through Welt's hand to
// the edges of the picture and change place every few pictures. Light only, nothing between them.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

#include "welt_plate.gdshaderinc"

uniform vec4 core : source_color = vec4(1.0, 0.62, 0.95, 1.0);
uniform vec4 glow : source_color = vec4(0.85, 0.05, 0.6, 1.0);
uniform vec2 hand = vec2(0.58, 0.4);
uniform float thin = 0.0016;
uniform float hold = 0.13; // seconds one set of lines stays
uniform float seconds = 0.75;

vec3 one(vec2 p, vec2 from, vec2 to, float seed, float jag, float width) {
	vec2 b = bolt(p, from, to, seed, jag);
	// Uneven along its length: hot stretches and nearly dark ones.
	float shine = 0.25 + 0.95 * smoothstep(0.3, 0.7, noise2(vec2(b.y * 9.0, seed)));
	return (core.rgb * line(b.x, thin * width) * 3.6 + glow.rgb * exp(-b.x / 0.0065) * 0.65) * shine;
}

void fragment() {
	float aspect = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	vec2 p = vec2((SCREEN_UV.x - 0.5) * aspect, SCREEN_UV.y - 0.5);
	vec2 h = place(hand.x, hand.y, aspect);
	float set = floor(age / hold);
	float into = fract(age / hold);
	vec3 col = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		float seed = set * 17.0 + float(i) * 5.0;
		// The lines leave the picture; the first two always cross it to the left and to the right.
		float turn = i == 0 ? 3.05 + hash1(seed) * 0.7 : (i == 1 ? -0.35 + hash1(seed) * 0.6 : hash1(seed + 1.0) * TAU);
		if (i > 2 && hash1(seed + 2.0) > 0.55) {
			continue;
		}
		vec2 to = h + vec2(cos(turn), sin(turn)) * (i < 2 ? 1.25 : 0.35 + 0.8 * hash1(seed + 3.0));
		col += one(p, h, to, seed, 0.13, i < 2 ? 1.0 : 0.75);
		// A branch off the first ones.
		if (i < 3) {
			vec2 mid = mix(h, to, 0.3 + 0.3 * hash1(seed + 4.0));
			float bend = turn + (hash1(seed + 6.0) > 0.5 ? 0.6 : -0.6);
			col += one(p, mid, mid + vec2(cos(bend), sin(bend)) * 0.4, seed + 3.0, 0.08, 0.6) * 0.8;
		}
	}
	col *= 1.0 - 0.5 * into;
	// Short white slivers and the glow at the hand.
	vec2 rel = p - h;
	float r = length(rel);
	float s = atan(rel.y, rel.x) / TAU * 30.0;
	float k = floor(s) + set * 31.0;
	float near = 0.05 + 0.16 * hash1(k);
	col += vec3(1.0, 0.8, 1.0) * line((fract(s) - 0.5) * r * TAU / 30.0, 0.0013) * step(near, r) * step(r, near + 0.035) * step(0.72, hash1(k + 5.0)) * 2.5;
	float pulse = 0.75 + 0.25 * sin(age * 40.0);
	col += (core.rgb * exp(-pow(r / 0.016, 2.0)) * 3.0 + glow.rgb * exp(-r / 0.045) * 1.5) * pulse;
	ALBEDO = col * gain;
	ALPHA = smoothstep(0.0, 0.03, age) * smoothstep(seconds, seconds - 0.05, age);
}
