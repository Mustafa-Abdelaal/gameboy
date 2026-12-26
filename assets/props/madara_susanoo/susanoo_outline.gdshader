shader_type spatial;
// The bright line around it: the same body a little larger, only its far side drawn. Nearly the same width at any distance.
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, ambient_light_disabled;
#include "susanoo_common.gdshaderinc"

uniform vec3 line_color = vec3(0.17, 0.06, 4.6);
uniform float pixels = 3.4;
uniform float most_metres = 0.16;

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
	ALBEDO = line_color;
	ALPHA = above_ground(height);
}
