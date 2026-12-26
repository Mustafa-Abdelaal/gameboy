shader_type spatial;
// The blue flesh. It mixes itself with the picture behind it, so arms never show their own insides.
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled, ambient_light_disabled;
#include "susanoo_common.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec3 mid_color : source_color = vec3(0.22, 0.34, 0.86);
uniform vec3 deep_color : source_color = vec3(0.10, 0.12, 0.46);
uniform vec3 light_color : source_color = vec3(0.36, 0.55, 1.0);
uniform vec3 edge_color : source_color = vec3(0.75, 0.97, 1.0);
uniform float solid : hint_range(0.0, 1.0) = 0.80;
uniform float cloud_size = 0.42;
uniform float cloud_drift = 0.10;
uniform float rim = 0.35;
uniform float glow = 1.0;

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
	vec3 color = mix(deep_color, mid_color, smoothstep(0.36, 0.56, c));
	float turn = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	color = mix(color, light_color, rim * smoothstep(0.45, 1.0, turn));
	vec3 behind = textureLod(screen, SCREEN_UV, 0.0).rgb;
	float burn = 1.0 - smoothstep(0.0, 0.05, left);
	ALBEDO = mix(mix(behind, color * glow, solid), edge_color * 1.8, burn);
	ALPHA = 1.0;
}
