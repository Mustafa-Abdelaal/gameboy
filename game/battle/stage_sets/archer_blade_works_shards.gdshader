shader_type spatial;
// Small blue splinters that drift in Archer's sword wasteland, each a slim diamond facing the camera.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, world_vertex_coords;
#include "res://game/battle/stage_sets/archer_blade_works_common.gdshaderinc"

uniform vec3 color : source_color = vec3(0.2, 0.7, 1.0);
uniform float strength = 2.0;
uniform float rise_metres = 0.35;
uniform vec2 size = vec2(0.05, 0.32);

varying float number;

void vertex() {
	vec3 middle = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	number = INSTANCE_CUSTOM.x;
	middle.y += mod(TIME * rise_metres * (0.4 + number) + INSTANCE_CUSTOM.y * 6.0, 6.0) - 3.0;
	float turn = (INSTANCE_CUSTOM.z - 0.5) * 2.4;
	vec2 bent = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * ((UV - 0.5) * size) * (0.5 + INSTANCE_CUSTOM.w);
	VERTEX = middle + INV_VIEW_MATRIX[0].xyz * bent.x - INV_VIEW_MATRIX[1].xyz * bent.y;
}

void fragment() {
	if (outside_dome(VERTEX, VIEW_MATRIX, PROJECTION_MATRIX)) {
		discard;
	}
	vec2 p = abs(UV - 0.5) * 2.0;
	float body = 1.0 - smoothstep(0.55, 1.0, p.x + p.y);
	ALBEDO = color * strength * body * (0.4 + 0.6 * abs(sin(TIME * 2.0 + number * 20.0)));
}
