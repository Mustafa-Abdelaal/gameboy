shader_type spatial;
// The soft light around the giant: a larger, smoother body whose edge fades out. Drawn before the flesh, which covers it.
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, ambient_light_disabled, blend_mix;
#include "susanoo_common.gdshaderinc"

uniform vec3 halo_color = vec3(0.04, 0.02, 1.9);
uniform float reach = 0.85;
uniform float strength : hint_range(0.0, 1.0) = 0.40;

varying vec3 rest;
varying float birth;
varying float height;

void vertex() {
	rest = vec3(UV.x, UV.y, UV2.x);
	birth = UV2.y;
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	VERTEX += NORMAL * reach / length(MODEL_MATRIX[1].xyz);
}

void fragment() {
	float left = left_over(birth, height, rest, going());
	float facing = abs(dot(normalize(NORMAL), VIEW));
	ALBEDO = halo_color;
	ALPHA = strength * pow(facing, 2.6) * above_ground(height) * smoothstep(0.0, 0.12, left);
}
