shader_type spatial;
// Dark smoke that climbs from the ground far off in the sword wasteland, one standing card a column, turned to the camera.
// INSTANCE_CUSTOM: a number of its own, half its width, its height.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://game/battle/stage_sets/blade_works_common.gdshaderinc"

varying vec3 at;
varying float number;

void vertex() {
	number = INSTANCE_CUSTOM.x;
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec3 way = CAMERA_POSITION_WORLD - foot;
	vec3 right = normalize(vec3(way.z, 0.0, -way.x));
	vec3 world = foot + right * VERTEX.x * INSTANCE_CUSTOM.y + vec3(0.0, (VERTEX.y + 1.0) * 0.5 * INSTANCE_CUSTOM.z, 0.0);
	at = world - CAMERA_POSITION_WORLD;  // seen from the camera: in a many-copies mesh NODE_POSITION_WORLD is the copy's own place, not the set's
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(world, 1.0));
}

void fragment() {
	float up = 1.0 - UV.y;
	float side = UV.x * 2.0 - 1.0 - sin(up * 5.0 + number * 20.0 - TIME * 0.15) * 0.18 * up - up * up * 0.25;
	float n = bw_noise(vec2(side * 2.2 + number * 50.0, up * 6.0 - TIME * 0.22)) * 0.6 + bw_noise(vec2(side * 5.0 - number * 30.0, up * 15.0 - TIME * 0.4)) * 0.4;
	float body = 1.0 - smoothstep(0.1 + up * 0.35, 0.3 + up * 0.5, abs(side) + (n - 0.5) * 0.5);
	vec3 color = mix(top_color * 0.4, sky_color(normalize(at)), 0.25 + up * 0.3);
	color = mix(color, fire_color * 0.35, exp(-up * 16.0) * 0.7);
	ALBEDO = color;
	ALPHA = clamp(body * smoothstep(0.0, 0.03, up) * (1.0 - smoothstep(0.55, 1.0, up)) * (0.45 + n * 0.6), 0.0, 1.0) * air.w * step(SWAP, opened);
}
