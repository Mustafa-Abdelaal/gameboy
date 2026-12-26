shader_type spatial;
// A body of light that covers what is behind it, so it still reads on a bright floor (added light washes
// out there): a ball, a beam (on a TUBE), a dome or a flat-walled band. Its colour runs from the outline
// (color_edge) through color_mid to the middle of the body (color_core), broken up by moving noise, with
// glowing cracks on top.
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform vec4 color_core : source_color = vec4(1.0);
uniform vec4 color_mid : source_color = vec4(0.5, 0.75, 1.0, 1.0);
uniform vec4 color_edge : source_color = vec4(0.1, 0.3, 1.0, 1.0);
uniform float intensity = 1.0;
// How straight a part faces the camera (0 outline, 1 middle) where mid and core are reached.
uniform float mid_at = 0.45;
uniform float core_at = 0.85;
// See-through share at the outline and in the middle.
uniform float alpha_edge = 0.9;
uniform float alpha_core = 1.0;
// Moving noise: cells round and along the body, how fast they run, how much they shift the colours.
uniform float detail = 10.0;
uniform float stretch = 6.0;
uniform float speed = 3.0;
uniform float rough = 0.35;
// Glowing cracks: how bright (0 = none) and how wide.
uniform float crack = 0.0;
uniform float crack_width = 0.08;
// Above 0: holes eaten out of the body by the noise (torn bands).
uniform float torn = 0.0;

void fragment() {
	float facing = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float n = gfx_ring_noise(vec2(UV.x * detail, UV.y * stretch - fx_age * speed), detail) * 0.65
			+ gfx_ring_noise(vec2(UV.x * detail * 3.0, UV.y * stretch * 3.0 - fx_age * speed * 1.7), detail * 3.0) * 0.35;
	float at = clamp(facing + (n - 0.5) * rough * 2.0, 0.0, 1.0);
	vec3 col = mix(color_edge.rgb, color_mid.rgb, smoothstep(0.0, mid_at, at));
	col = mix(col, color_core.rgb, smoothstep(mid_at, core_at, at));
	float a = mix(alpha_edge, alpha_core, facing);
	if (crack > 0.0) {
		float c = gfx_ring_noise(vec2(UV.x * detail * 1.5 + n, UV.y * stretch * 1.5 + n), detail * 1.5);
		float line = exp(-abs(c - 0.5) / max(crack_width, 0.001));
		col = mix(col, color_core.rgb, clamp(line * crack, 0.0, 1.0));
		a = max(a, line * crack);
	}
	if (torn > 0.0) {
		a *= smoothstep(torn - 0.08, torn + 0.08, n);
	}
	ALBEDO = col * intensity;
	ALPHA = clamp(a * fx_fade, 0.0, 1.0);
}
