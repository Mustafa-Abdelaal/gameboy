shader_type spatial;
// One thick crescent of the drop (drop_arc_left.obj and drop_arc_right.obj). U runs along it, V from its outer edge (0) to
// its inner edge (1). It sweeps out, is pale and streaked inside, and melts until only its thin violet edge is left.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"
#include "res://assets/effects/flame_reaver/drop_noise.gdshaderinc"

uniform vec4 color_hot : source_color = vec4(0.97, 0.91, 1.0, 1.0);
uniform vec4 color_mid : source_color = vec4(0.5, 0.12, 1.0, 1.0);
uniform vec4 color_dark : source_color = vec4(0.015, 0.004, 0.04, 1.0);
uniform float intensity = 1.5;
uniform float sweep = 0.16;      // seconds until it has reached its tip
uniform float melt_from = 0.25;  // share of its life
uniform bool shade = false;      // the dark band under it

void fragment() {
	float u = UV.x;
	float v = UV.y;
	float head = fx_age / sweep;
	float on = 1.0 - smoothstep(head - 0.10, head, u);
	if (shade) {
		float soft = smoothstep(0.0, 0.35, v) * smoothstep(1.0, 0.5, v) * smoothstep(1.0, 0.8, u);
		ALBEDO = color_dark.rgb * soft * on * fx_fade;
		ALPHA = soft * on * fx_fade * 0.85;
	} else {
		float lines = drop_noise(vec2(u * 4.0 - fx_age * 2.5, v * 15.0)) * 0.6 + drop_noise(vec2(u * 9.0 - fx_age * 4.0, v * 38.0)) * 0.4;
		float melt = smoothstep(melt_from, 0.9, fx_progress) * 1.25 - 0.12;
		float holes = drop_noise(vec2(u * 7.0, v * 3.0 + 4.0)) * 0.45 + (1.0 - v) * 0.3 + lines * 0.25;
		float body = smoothstep(melt - 0.10, melt + 0.10, holes) * smoothstep(1.0, 0.62, v);
		float edge = smoothstep(0.0, 0.025, v) * (1.0 - smoothstep(0.05, 0.13, v));
		float glow = 1.0 - smoothstep(0.0, 0.4, v);
		vec3 col = mix(color_mid.rgb, color_hot.rgb, smoothstep(0.50, 0.12, v * 0.95 + (lines - 0.5) * 1.5 + max(melt, 0.0) * 0.4));
		col = mix(col, color_dark.rgb, smoothstep(0.52, 0.72, lines + v * 0.16) * smoothstep(0.22, 0.6, v) * 0.9);
		float all = on * fx_fade;
		vec3 light = col * body * intensity + color_mid.rgb * glow * 0.25 * intensity + mix(color_mid.rgb, color_hot.rgb, 1.0 - melt) * edge * intensity * 1.5;
		ALBEDO = light * all;
		ALPHA = clamp(body * mix(0.95, 0.6, v) + edge, 0.0, 1.0) * all;
	}
}
