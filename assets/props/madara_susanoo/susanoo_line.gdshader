shader_type spatial;
// The drawn lines on the skin: a bright middle with soft light beside it. COLOR.r = across, COLOR.g = strength.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled, blend_mix;
#include "susanoo_common.gdshaderinc"

uniform vec3 core_color = vec3(0.80, 0.62, 3.8);
uniform vec3 soft_color = vec3(0.14, 0.07, 2.0);
// The bright middle is never wider than this many pixels to each side.
uniform float most_pixels = 1.25;
uniform float core_width : hint_range(0.01, 0.9) = 0.179;
uniform float soft : hint_range(0.0, 1.0) = 0.34;
uniform float pull = 0.10;

varying vec3 rest;
varying float birth;
varying float height;

void vertex() {
	rest = vec3(UV.x, UV.y, UV2.x);
	birth = UV2.y;
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	vec3 view = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(view, 1.0);
	vec4 near = PROJECTION_MATRIX * vec4(view * (1.0 - pull / length(view)), 1.0);
	POSITION.z = near.z / near.w * POSITION.w;
}

void fragment() {
	if (left_over(birth, height, rest, going()) < 0.0) {
		discard;
	}
	float off = abs(COLOR.r * 2.0 - 1.0);
	float wide = min(core_width * COLOR.g, most_pixels * fwidth(off));
	float core = 1.0 - smoothstep(wide * 0.72, wide * 1.15 + fwidth(off), off);
	float around = pow(max(0.0, 1.0 - off), 2.0) * soft * COLOR.g;
	float alpha = max(core, around);
	ALBEDO = mix(soft_color, core_color, core);
	ALPHA = alpha * above_ground(height);
}
