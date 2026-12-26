shader_type spatial;
// The sky of the sword wasteland, seen from inside a ball. It stands from the moment the light hides the picture.
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
#include "res://game/battle/stage_sets/blade_works_common.gdshaderinc"

uniform float drift = 0.004;  // cloud speed

varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	if (opened < SWAP) {
		discard;
	}
	vec3 way = normalize(at);
	vec3 color = sky_color(way);
	float h = max(way.y, 0.0);
	// Clouds lie on a flat ceiling, so they draw together towards the horizon.
	vec2 p = way.xz / (h + 0.12);
	float slow = TIME * drift;
	float thin = bw_noise(p * vec2(0.9, 2.6) + slow) * 0.55 + bw_noise(p * vec2(2.3, 6.1) - slow * 2.0) * 0.3 + bw_noise(p * vec2(5.0, 13.0)) * 0.15;
	float cloud = smoothstep(0.52, 0.8, thin) * smoothstep(0.02, 0.12, h) * (1.0 - smoothstep(0.55, 0.9, h));
	color = mix(color, haze_color * 1.15, cloud * 0.55 * (1.0 - air.w));
	// Thick rolling smoke instead, where the hero's world has it.
	float roll = bw_noise(p * 0.8 + slow * 3.0) * 0.6 + bw_noise(p * 2.1 - slow * 5.0) * 0.4;
	color = mix(color, mix(top_color * 0.35, middle_color, smoothstep(0.45, 0.8, roll)), smoothstep(0.25, 0.6, roll) * smoothstep(0.03, 0.35, h) * 0.85 * air.w);
	ALBEDO = color;
}
