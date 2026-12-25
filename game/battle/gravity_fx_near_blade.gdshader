shader_type spatial;
// A crystal blade right in front of the lens (Mydei's ultimate): out of focus, so only a soft wedge with
// a dark side, a glowing side and a hot tip. A flat square placed by its layer in the camera's space.
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform vec4 color_dark : source_color = vec4(0.12, 0.0, 0.015, 1.0);
uniform vec4 color_body : source_color = vec4(0.7, 0.01, 0.03, 1.0);
uniform vec4 color_hot : source_color = vec4(1.0, 0.5, 0.36, 1.0);
uniform float intensity = 1.0;
// Half width at the foot, where the cut between the two sides runs (-1 to 1), and how soft (blurred) it is.
uniform float wide = 0.24;
uniform float ridge = -0.2;
uniform float blur = 0.09;
// How high up the heat starts (0 foot, 1 tip).
uniform float hot_from = 0.35;

void fragment() {
	float up = 1.0 - UV.y;
	float x = (UV.x - 0.5) * 2.0;
	float half_width = wide * (1.0 - up * 0.97);
	float inside = 1.0 - smoothstep(half_width - blur * 0.5, half_width + blur * 0.5, abs(x));
	inside *= smoothstep(0.0, 0.25, up) * (1.0 - smoothstep(0.86, 1.0, up));
	float side = smoothstep(-blur, blur, x - ridge * half_width);
	float cloud = gfx_noise(UV * vec2(7.0, 4.0) + 3.0);
	vec3 col = mix(color_dark.rgb, color_body.rgb, side * 0.8 + cloud * 0.25);
	float heat = smoothstep(hot_from, 1.0, up);
	col = mix(col, color_hot.rgb * intensity, heat * mix(0.35, 1.0, side));
	col += color_hot.rgb * 0.3 * exp(-pow((x - ridge * half_width) / (blur * 0.6), 2.0)) * up;
	ALBEDO = col;
	ALPHA = clamp(inside * fx_fade, 0.0, 1.0);
}
