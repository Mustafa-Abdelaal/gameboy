shader_type spatial;
// The ring of fire that runs outward and draws the edge of the sword wasteland. A tube of radius 1 and height 1.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://game/battle/stage_sets/blade_works_common.gdshaderinc"

uniform float tongues = 90.0;  // round the whole ring
uniform float low_metres = 0.9;
uniform float high_metres = 6.0;

void vertex() {
	float ring = ring_metres(opened);
	VERTEX.xz *= ring;
	VERTEX.y *= mix(low_metres, high_metres, clamp(ring / 60.0, 0.0, 1.0));
}

void fragment() {
	float up = 1.0 - UV.y;
	float t = TIME;
	float n = bw_round_noise(vec2(UV.x * tongues, up * 1.6 - t * 2.2), tongues) * 0.6
			+ bw_round_noise(vec2(UV.x * tongues * 3.0, up * 3.5 - t * 4.0), tongues * 3.0) * 0.4;
	float flame = smoothstep(up, up + 0.28, n * 1.15);
	float foot = exp(-up * 7.0);
	// Once the world stands it goes out, and only where there is smoke a low line of fire stays at the edge.
	float stays = mix(1.0, air.w * 0.35, smoothstep(0.8, 1.0, opened)) * smoothstep(0.0, 0.06, opened);
	ALBEDO = mix(fire_color, vec3(fire_color.r, fire_color.r * 0.75, fire_color.r * 0.4), foot) * (flame + foot * 1.4) * stays;
}
