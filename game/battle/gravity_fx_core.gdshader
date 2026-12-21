shader_type spatial;
// The singularity: a near-black sphere with a razor-thin, burning rim that goes white-hot at a
// few hotspots on its edge, and only the faintest violet current right inside it. Writes depth so
// the accretion disc behind it is hidden and the near side still reads in front.
render_mode unshaded, blend_mix, depth_draw_always, cull_back, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform vec4 color_core : source_color = vec4(0.004, 0.0, 0.01, 1.0);
uniform vec4 color_swirl : source_color = vec4(0.3, 0.1, 0.7, 1.0);
uniform vec4 color_rim : source_color = vec4(1.0, 0.12, 0.94, 1.0);
uniform vec4 color_hot : source_color = vec4(1.0, 0.94, 1.0, 1.0);
uniform float rim_power = 12.0;
uniform float rim_intensity = 5.0;
// How strongly the rim is broken up around the silhouette (0 = an even, clean ring).
uniform float rim_break = 0.4;
uniform float rim_detail = 7.0;
// View-space angles (radians) on the rim that burn white-hot, with their width and gain.
uniform float hot_angle_1 = 0.61;
uniform float hot_angle_2 = -2.53;
uniform float hot_angle_3 = -1.57;
uniform float hot_width = 0.45;
uniform float hot_gain = 1.0;
uniform float swirl_power = 4.0;
uniform float swirl_gain = 0.55;
uniform float speed = 0.6;
uniform float wobble = 0.03;

void vertex() {
	float n = gfx_noise(UV * vec2(12.0, 8.0) + vec2(fx_age * speed * 3.0, fx_age * speed));
	VERTEX += NORMAL * (n - 0.5) * wobble;
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = 1.0 - facing;
	// Slow violet currents, kept tight against the edge so the middle stays black.
	vec2 q = vec2(UV.x * 6.0 + UV.y * 5.0 - fx_age * speed, UV.y * 9.0 + fx_age * speed * 0.5);
	float n = gfx_noise(q) * 0.6 + gfx_noise(q * 2.7) * 0.4;
	vec3 col = color_core.rgb;
	col += color_swirl.rgb * smoothstep(0.45, 0.85, n) * pow(edge, swirl_power) * swirl_gain;
	// The rim: very thin, uneven around the edge, white-hot at its hotspots.
	float ang = atan(NORMAL.y, NORMAL.x);
	float rim = pow(edge, rim_power);
	float mott = gfx_ring_noise(vec2(ang / TAU * rim_detail * 2.0, fx_age * speed * 0.6), rim_detail * 2.0);
	rim *= mix(1.0 - rim_break, 1.0, smoothstep(0.2, 0.72, mott));
	float hot = exp(-pow((ang - hot_angle_1) / max(hot_width, 0.001), 2.0));
	hot += exp(-pow((ang - hot_angle_2) / max(hot_width, 0.001), 2.0));
	hot += 0.6 * exp(-pow((ang - hot_angle_3) / max(hot_width, 0.001), 2.0));
	hot = clamp(hot * hot_gain, 0.0, 1.0);
	vec3 rim_col = mix(color_rim.rgb, color_hot.rgb, hot);
	col += rim_col * rim * rim_intensity * (1.0 + 1.8 * hot);
	ALBEDO = col;
	ALPHA = clamp(fx_fade, 0.0, 1.0);
}
