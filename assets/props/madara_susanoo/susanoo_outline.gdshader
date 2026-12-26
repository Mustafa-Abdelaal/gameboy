shader_type spatial;
// The bright line around it: the same body a little larger, only its far side drawn. Nearly the same width at any distance.
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, ambient_light_disabled;
#include "susanoo_common.gdshaderinc"

uniform vec3 line_color : source_color = vec3(0.62, 0.86, 1.0);
uniform float glow = 1.5;
uniform float pixels = 3.2;
uniform float most_metres = 0.14;

varying vec3 rest;
varying float birth;
varying float height;

void vertex() {
	rest = vec3(UV.x, UV.y, UV2.x);
	birth = UV2.y;
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	float far = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float metres = min(pixels * far * 2.0 / (PROJECTION_MATRIX[1][1] * 1080.0), most_metres);
	float big = length(MODEL_MATRIX[1].xyz);
	metres *= 0.55 + 0.9 * noise3(rest * 0.9);
	VERTEX += NORMAL * metres / big;
}

void fragment() {
	if (left_over(birth, height, rest, going()) < 0.0) {
		discard;
	}
	ALBEDO = line_color * glow;
	ALPHA = 1.0;
}
