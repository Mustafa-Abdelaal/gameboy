shader_type spatial;
// The light that fills the picture while the world is exchanged for the sword wasteland: everything outside the ring of
// fire drowns in it, and at the exchange the whole picture but the fighters. A ball round the set, drawn over everything.
render_mode unshaded, blend_mix, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://game/battle/stage_sets/blade_works_common.gdshaderinc"

uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 fighters = vec3(0.0, 11.5, 4.5);  // z from, z to, metres round that line

void fragment() {
	float strength = light_share(opened);
	if (opened <= 0.0 || opened >= 0.8) {
		discard;
	}
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_map, SCREEN_UV).r, 1.0);
	vec3 at = (inverse(MODEL_MATRIX) * INV_VIEW_MATRIX * vec4(seen.xyz / seen.w, 1.0)).xyz;
	float outside = smoothstep(-2.0, 3.0, length(at.xz) - ring_metres(opened));
	float at_exchange = smoothstep(0.34, 0.42, opened) * (1.0 - smoothstep(0.47, 0.6, opened));
	// What stands low round the fight inside the ring is still the arena's own edge: it burns.
	float round_fight = length(vec2(at.x, at.z - clamp(at.z, fighters.x, fighters.y)));
	float edge_burns = (1.0 - smoothstep(-1.0, 1.0, length(at.xz) - ring_metres(opened))) * smoothstep(7.0, 9.0, round_fight) * smoothstep(0.05, 0.2, at.y) * (1.0 - smoothstep(1.0, 1.4, at.y)) * (1.0 - smoothstep(0.42, 0.46, opened));
	float near = round_fight;
	float fighter = (1.0 - smoothstep(fighters.z - 1.0, fighters.z, near)) * (1.0 - smoothstep(2.6, 3.4, at.y)) * smoothstep(0.03, 0.2, at.y);
	ALBEDO = mix(haze_color, vec3(1.0, 0.93, 0.82), 0.65) * 1.25;
	float light = clamp(max(outside * strength, at_exchange * mix(1.0, 0.45, fighter)), 0.0, 1.0);
	ALBEDO = mix(fire_color * 0.5, ALBEDO, clamp(light / max(max(light, edge_burns * 0.85), 0.001), 0.0, 1.0));
	ALPHA = max(light, edge_burns * 0.85);
}
