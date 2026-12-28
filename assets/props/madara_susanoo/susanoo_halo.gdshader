shader_type spatial;
// The soft light around the giant: a larger, smoother body whose edge fades out. Drawn before the flesh, which covers it.
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, ambient_light_disabled, blend_mix;
#include "susanoo_common.gdshaderinc"

uniform vec3 halo_color = vec3(0.12, 0.05, 2.7);
uniform float reach = 0.80;
uniform float strength : hint_range(0.0, 1.0) = 0.62;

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
	// licks of light, not a smooth skin
	float licks = noise3(vec3(rest.x * 1.5, rest.y * 0.7 - TIME * 1.4, rest.z * 1.5)) * 0.6 + noise3(vec3(rest.x * 4.0, rest.y * 1.8 - TIME * 2.4, rest.z * 4.0)) * 0.4;
	ALPHA = strength * smoothstep(0.18, 0.62, pow(facing, 1.5) * (0.45 + 1.1 * licks)) * above_ground(height) * smoothstep(0.0, 0.12, left);
}
