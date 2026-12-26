shader_type spatial;
// The flame blades: bright cyan, almost white in the middle. COLOR.r = across, COLOR.g = from the hilt to the tip.
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled, ambient_light_disabled;
#include "susanoo_common.gdshaderinc"

uniform vec3 middle_color : source_color = vec3(0.86, 1.0, 1.0);
uniform vec3 blade_color : source_color = vec3(0.30, 0.82, 1.0);
uniform vec3 edge_color : source_color = vec3(0.10, 0.42, 1.0);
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
	float left = left_over(birth, height, rest, going());
	if (left < 0.0) {
		discard;
	}
	float off = abs(COLOR.r * 2.0 - 1.0);
	float mottle = cloud(vec3(COLOR.r * 3.2, COLOR.g * 9.0 - TIME * 0.9, TIME * 0.3));
	float heat = 1.0 - off + (mottle - 0.5) * 1.1;
	vec3 color = mix(edge_color, blade_color, smoothstep(-0.05, 0.30, heat));
	color = mix(color, middle_color * glow, smoothstep(0.38, 0.72, heat));
	float turn = 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	color = mix(color, middle_color * glow, smoothstep(0.72, 0.9, turn) * 0.8);
	ALBEDO = color;
	ALPHA = 1.0;
}
