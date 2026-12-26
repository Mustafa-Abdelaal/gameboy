shader_type spatial;
// The blue flesh. It mixes itself with the picture behind it, so arms never show their own insides.
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled, ambient_light_disabled;
#include "susanoo_common.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec3 mid_color = vec3(0.070, 0.022, 0.90);
uniform vec3 deep_color = vec3(0.042, 0.015, 0.27);
uniform vec3 light_color = vec3(0.10, 0.04, 1.5);
uniform vec3 edge_color = vec3(0.10, 0.90, 4.5);
uniform float solid : hint_range(0.0, 1.0) = 0.86;
uniform float cloud_size = 0.62;
uniform float cloud_drift = 0.10;
uniform float rim = 0.55;

varying vec3 rest;
varying float birth;
varying float height;

void vertex() {
	rest = vec3(UV.x, UV.y, UV2.x);
	birth = UV2.y;
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float left = left_over(birth, height, rest, going());
	if (left < 0.0) {
		discard;
	}
	vec3 p = rest * cloud_size;
	p.y -= TIME * cloud_drift;
	float c = cloud(p + cloud(p * 0.8 + 3.0) * 1.2);
	vec3 color = mix(deep_color, mid_color, smoothstep(0.38, 0.58, c));
	float turn = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	color = mix(color, light_color, rim * smoothstep(0.45, 1.0, turn));
	vec3 behind = textureLod(screen, SCREEN_UV, 0.0).rgb;
	float burn = 1.0 - smoothstep(0.0, 0.05, left);
	ALBEDO = mix(mix(behind, color, solid * above_ground(height)), edge_color, burn);
	ALPHA = 1.0;
}
