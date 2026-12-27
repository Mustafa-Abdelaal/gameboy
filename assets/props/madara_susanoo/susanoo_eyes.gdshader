shader_type spatial;
// The four small eyes: flat white-cyan light.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled;
#include "susanoo_common.gdshaderinc"

uniform vec3 eye_color : source_color = vec3(0.86, 1.0, 1.0);
uniform float glow = 1.5;

varying vec3 rest;
varying float birth;
varying float height;

void vertex() {
	rest = vec3(UV.x, UV.y, UV2.x);
	birth = UV2.y;
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	if (left_over(birth, height, rest, going()) < 0.0) {
		discard;
	}
	ALBEDO = eye_color * glow;
	ALPHA = 1.0;
}
