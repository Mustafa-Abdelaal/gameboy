shader_type spatial;
// The pale ribs and spine inside the chest. Their depth is pulled to the viewer, so they show through the flesh
// around them but stay behind an arm that passes in front. Clear from behind, only a hint from the front.
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled, ambient_light_disabled, blend_mix;
#include "susanoo_common.gdshaderinc"

uniform vec3 bone_color = vec3(0.16, 0.10, 1.35);
uniform vec3 edge_color = vec3(0.21, 0.13, 2.9);
uniform float solid : hint_range(0.0, 1.0) = 0.42;
uniform float from_front : hint_range(0.0, 1.0) = 0.10;
uniform float pull = 1.9;  // seen from the front
uniform float pull_behind = 4.6;

varying vec3 rest;
varying float birth;
varying float height;
varying float seen;

void vertex() {
	rest = vec3(UV.x, UV.y, UV2.x);
	birth = UV2.y;
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	vec3 to_camera = normalize(INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz);
	float front = smoothstep(-0.25, 0.35, dot(to_camera, normalize(MODEL_MATRIX[2].xyz)));
	// they grow first: until the flesh is there, they are clear from every side
	seen = mix(1.0, from_front, front * smoothstep(0.25, 0.55, build));
	vec3 view = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(view, 1.0);
	vec4 near = PROJECTION_MATRIX * vec4(view * (1.0 - mix(pull_behind, pull, front) / length(view)), 1.0);
	POSITION.z = near.z / near.w * POSITION.w;
}

void fragment() {
	if (left_over(birth, height, rest, going()) < 0.0) {
		discard;
	}
	float turn = 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float edge = turn * turn * 0.35 + 0.65 * smoothstep(0.55, 0.85, turn);
	ALBEDO = mix(bone_color, edge_color, edge);
	ALPHA = mix(solid, 0.80, edge) * seen * above_ground(height);
}
