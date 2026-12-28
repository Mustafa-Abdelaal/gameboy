shader_type spatial;
// The storm clouds of Archer's sword wasteland, seen from inside a ball.
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
#include "res://game/battle/stage_sets/archer_blade_works_common.gdshaderinc"

uniform float land_below = 58.0;  // metres from the camera of the sky shot down to the ground

varying vec3 at;
varying vec3 world;

void vertex() {
	at = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float light = outside_dome(VERTEX, VIEW_MATRIX, PROJECTION_MATRIX) ? outside_light : 1.0;
	// Below the horizon the wasteland goes on past the edge of the ground.
	vec3 look = normalize(world - CAMERA_POSITION_WORLD);
	float down = smoothstep(0.2, 0.6, -look.y);
	vec3 color = storm_sky(normalize(at), TIME);
	if (down > 0.0) {
		vec2 land = CAMERA_POSITION_WORLD.xz + look.xz / -look.y * land_below - burst_at.xz;
		color = mix(color, land_from_above(land, TIME), down);
	}
	ALBEDO = color * light;
}
