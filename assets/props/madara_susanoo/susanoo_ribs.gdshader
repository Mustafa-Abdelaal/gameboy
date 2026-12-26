shader_type spatial;
// The pale ribs and spine inside the chest. Their depth is pulled to the viewer, so they show through the flesh
// around them but stay behind an arm that passes in front.
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled, ambient_light_disabled, blend_mix;
#include "susanoo_common.gdshaderinc"

uniform vec3 bone_color : source_color = vec3(0.50, 0.58, 0.95);
uniform vec3 edge_color : source_color = vec3(0.72, 0.92, 1.0);
uniform float solid : hint_range(0.0, 1.0) = 0.42;
uniform float glow = 1.15;
uniform float pull = 1.9;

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
	float turn = 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float edge = smoothstep(0.62, 0.82, turn);
	ALBEDO = mix(bone_color, edge_color * glow, edge);
	ALPHA = mix(solid, 0.85, edge);
}
