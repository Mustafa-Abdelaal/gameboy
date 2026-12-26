shader_type spatial;
// Torn flames that stand off the skin. COLOR.r = along the strip, COLOR.g = from the skin (0) to the tip (1), COLOR.b = its own number.
render_mode unshaded, cull_disabled, depth_draw_always, shadows_disabled, ambient_light_disabled;
#include "susanoo_common.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec3 mid_color : source_color = vec3(0.17, 0.26, 0.74);
uniform vec3 deep_color : source_color = vec3(0.07, 0.08, 0.34);
uniform vec3 line_color : source_color = vec3(0.62, 0.86, 1.0);
uniform float solid : hint_range(0.0, 1.0) = 0.82;
uniform float glow = 1.4;
uniform float teeth = 1.15;
uniform float lean = 1.6;
uniform float drift = 0.45;
uniform float pixels = 2.4;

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
	float along = COLOR.r * 12.0;
	float v = COLOR.g;
	vec3 p = vec3((along - v * lean * 0.5) * teeth, v * 1.5 - TIME * drift, COLOR.b * 40.0 + TIME * 0.12);
	float ragged = noise3(p) * 0.62 + noise3(p * vec3(2.6, 2.0, 1.3) + 5.0) * 0.30 + noise3(p * vec3(6.0, 3.0, 1.0)) * 0.08;
	float field = ragged * 1.25 - v * 0.86 + 0.03;
	float ends = smoothstep(0.0, 0.05, field);
	if (field < 0.0) {
		discard;
	}
	float line = 1.0 - smoothstep(0.6, 1.0, field / max(fwidth(field) * pixels, 1e-5));
	vec3 color = mix(deep_color, mid_color, smoothstep(0.36, 0.6, cloud(rest * 0.5 - vec3(0.0, TIME * 0.1, 0.0))));
	vec3 behind = textureLod(screen, SCREEN_UV, 0.0).rgb;
	ALBEDO = mix(mix(behind, color, solid), line_color * glow, line);
	ALPHA = 1.0;
}
