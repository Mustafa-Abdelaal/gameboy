shader_type spatial;
// The planted swords as near-black silhouettes, a thin blue edge on those near Archer. All of one kind in one draw call.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://game/battle/stage_sets/archer_blade_works_common.gdshaderinc"

uniform vec3 iron : source_color = vec3(0.02, 0.018, 0.03);
uniform vec3 edge : source_color = vec3(0.1, 0.35, 0.8);
uniform vec3 far_haze : source_color = vec3(0.16, 0.09, 0.09);
uniform float edge_metres = 9.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (outside_dome(VERTEX, VIEW_MATRIX, PROJECTION_MATRIX)) {
		discard;
	}
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	float near = exp(-length(world.xz - burst_at.xz) / edge_metres);
	float down = smoothstep(0.35, 0.85, normalize(CAMERA_POSITION_WORLD - world).y);  // seen from above they stay dark
	vec3 color = iron + edge * rim * (0.2 + near * 1.4);
	ALBEDO = mix(color, far_haze, smoothstep(22.0, 90.0, length(VERTEX)) * 0.8 * (1.0 - down * 0.75));
}
