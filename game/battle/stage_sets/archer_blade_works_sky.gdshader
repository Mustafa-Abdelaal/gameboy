shader_type spatial;
// The storm clouds of Archer's sword wasteland, seen from inside a ball.
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
#include "res://game/battle/stage_sets/archer_blade_works_common.gdshaderinc"

varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float light = outside_dome(VERTEX, VIEW_MATRIX, PROJECTION_MATRIX) ? outside_light : 1.0;
	ALBEDO = storm_sky(normalize(at), TIME) * light;
}
