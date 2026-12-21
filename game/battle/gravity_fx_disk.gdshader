shader_type spatial;
// A swirling disk of light on a flat quad: the matter round the singularity, the well on the floor,
// and the sigil under the caster. Spiral streaks wind in (speed above 0) or out, with thin orbit
// lines and tick marks on top.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform vec4 color_hot : source_color = vec4(1.0, 0.85, 0.6, 1.0);
uniform vec4 color_mid : source_color = vec4(0.6, 0.25, 1.0, 1.0);
uniform vec4 color_edge : source_color = vec4(0.12, 0.05, 0.45, 1.0);
uniform float intensity = 1.5;
uniform float inner_radius = 0.25;
uniform float outer_radius = 0.95;
uniform float arms = 5.0;
uniform float twist = 2.5;
uniform float speed = 0.8;
uniform float streak_sharpness = 2.5;
uniform float streak_strength = 1.0;
uniform float orbit_lines = 3.0;
uniform float orbit_strength = 0.5;
uniform float ticks = 0.0;
// Dark lanes through the disc, brighter on one side, a hotter inner edge band and where the
// outer edge starts to fade. Defaults keep the old look.
uniform float lane_strength = 0.0;
uniform float lane_count = 4.0;
uniform float uneven = 0.0;
uniform float inner_fade = 0.75;
uniform float outer_fade = 0.6;
uniform float heat_power = 2.0;
uniform float inner_edge_gain = 0.6;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float ang = atan(p.y, p.x) / TAU + 0.5;
	float band = smoothstep(inner_radius * inner_fade, inner_radius, r) * (1.0 - smoothstep(outer_radius * outer_fade, outer_radius, r));
	float flow = fx_age * speed;
	float u = ang * arms + r * twist + flow;
	float s = gfx_ring_noise(vec2(u, r * 6.0 + flow * 2.0), arms) * 0.65
			+ gfx_ring_noise(vec2(u * 3.0, r * 17.0 + flow * 4.0), arms * 3.0) * 0.35;
	float streaks = pow(s, streak_sharpness) * band * streak_strength * 2.0;
	float orbit = 0.0;
	for (float i = 0.0; i < orbit_lines; i += 1.0) {
		float rr = mix(inner_radius, outer_radius, (i + 0.5) / orbit_lines);
		float cut = smoothstep(0.25, 0.45, gfx_ring_noise(vec2(ang * 7.0 + flow * (1.5 - i * 0.4) + i * 3.0, i), 7.0));
		orbit += exp(-abs(r - rr) * 220.0) * cut;
	}
	float tick = 0.0;
	if (ticks > 0.0) {
		float t = fract(ang * ticks + flow * 0.1);
		tick = step(0.82, t) * smoothstep(0.02, 0.0, abs(r - outer_radius * 0.92) - 0.035);
		tick += exp(-abs(r - outer_radius) * 180.0) + exp(-abs(r - inner_radius) * 180.0);
	}
	float lanes = 1.0;
	if (lane_strength > 0.0) {
		float ln = gfx_ring_noise(vec2(ang * lane_count + r * twist * 0.55 + flow * 0.35, r * 3.0 + flow * 0.2), lane_count);
		float ln2 = gfx_ring_noise(vec2(ang * lane_count * 2.0 - r * 3.0 - flow * 0.5, r * 7.0 + flow * 0.3), lane_count * 2.0);
		float ln3 = gfx_ring_noise(vec2(ang * lane_count * 3.0 + r * 2.0, r * 11.0 - flow * 0.6), lane_count * 3.0);
		lanes = mix(1.0, smoothstep(0.42, 0.53, ln * 0.45 + ln2 * 0.34 + ln3 * 0.21), lane_strength);
	}
	float dim = 1.0;
	if (uneven > 0.0) {
		float side = gfx_ring_noise(vec2(ang * 2.0 + flow * 0.25, 5.0), 2.0);
		dim = mix(1.0, 0.15 + 0.85 * side, uneven);
	}
	float heat = pow(1.0 - smoothstep(inner_radius, outer_radius, r), heat_power);
	vec3 col = mix(color_edge.rgb, color_mid.rgb, smoothstep(outer_radius, mix(inner_radius, outer_radius, 0.45), r));
	col = mix(col, color_hot.rgb, clamp(heat * mix(1.0, 0.35 + 0.65 * lanes, lane_strength), 0.0, 1.0));
	col *= mix(1.0, 0.12 + 0.88 * lanes, lane_strength);
	float inner_glow = exp(-abs(r - inner_radius) * 16.0) * streak_strength * inner_edge_gain;
	float body = (streaks + orbit * orbit_strength + tick * 0.7) * lanes;
	body += inner_glow * mix(1.0, lanes, lane_strength);
	float a = body * dim;
	ALBEDO = col * intensity;
	ALPHA = clamp(a * fx_fade, 0.0, 1.0);
}
