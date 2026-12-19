shader_type spatial;
// The singularity: a solid black ball with a hot rim and slow violet currents near its edge.
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform vec4 color_core : source_color = vec4(0.0, 0.0, 0.01, 1.0);
uniform vec4 color_swirl : source_color = vec4(0.3, 0.1, 0.7, 1.0);
uniform vec4 color_rim : source_color = vec4(1.0, 0.8, 0.55, 1.0);
uniform float rim_power = 3.0;
uniform float rim_intensity = 3.0;
uniform float speed = 0.6;
uniform float wobble = 0.03;

void vertex() {
	float n = gfx_noise(UV * vec2(12.0, 8.0) + vec2(fx_age * speed * 3.0, fx_age * speed));
	VERTEX += NORMAL * (n - 0.5) * wobble;
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = 1.0 - facing;
	vec2 q = vec2(UV.x * 6.0 + UV.y * 5.0 - fx_age * speed, UV.y * 9.0 + fx_age * speed * 0.5);
	float n = gfx_noise(q) * 0.6 + gfx_noise(q * 2.7) * 0.4;
	vec3 col = color_core.rgb;
	col += color_swirl.rgb * smoothstep(0.45, 0.85, n) * pow(edge, 1.4) * 2.0;
	col += color_rim.rgb * pow(edge, rim_power) * rim_intensity;
	ALBEDO = col;
	ALPHA = clamp(fx_fade, 0.0, 1.0);
}
