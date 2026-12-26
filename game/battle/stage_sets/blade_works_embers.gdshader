shader_type spatial;
// Glowing sparks that rise over the sword wasteland, one card each. INSTANCE_CUSTOM: a number of its own, metres it rises,
// seconds that takes, half its size.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://game/battle/stage_sets/blade_works_common.gdshaderinc"

varying float glow;

void vertex() {
	float number = INSTANCE_CUSTOM.x;
	float age = fract(TIME / INSTANCE_CUSTOM.z + number);
	vec3 at = MODEL_MATRIX[3].xyz;
	at.y += age * INSTANCE_CUSTOM.y;
	at.xz += vec2(sin(age * 9.0 + number * TAU), cos(age * 7.0 + number * 40.0)) * 0.5 + vec2(1.4, 0.5) * age * INSTANCE_CUSTOM.y * 0.35;
	vec3 seen = (VIEW_MATRIX * vec4(at, 1.0)).xyz + vec3(VERTEX.xy, 0.0) * INSTANCE_CUSTOM.w;
	POSITION = PROJECTION_MATRIX * vec4(seen, 1.0);
	glow = smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.6, 1.0, age)) * step(SWAP, opened) * (0.6 + 0.4 * sin(TIME * 11.0 + number * 90.0));
}

void fragment() {
	ALBEDO = fire_color * glow * air.w * (1.0 - smoothstep(0.35, 1.0, length(UV * 2.0 - 1.0)));
}
