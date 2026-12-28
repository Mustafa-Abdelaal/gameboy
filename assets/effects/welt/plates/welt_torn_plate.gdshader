shader_type spatial;
// Behind Welt with his hand on his face: a slab of white light tears the dark open. Its lower edge is
// torn into fine upright shreds, magenta where they end. He stands in front of it as a dark shape.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "welt_plate.gdshaderinc"

uniform vec4 magenta : source_color = vec4(1.0, 0.03, 0.72, 1.0);
uniform float seconds = 0.24;

void fragment() {
	float aspect = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	float x = SCREEN_UV.x;
	float t = age / seconds;
	float open = smoothstep(0.0, 1.0, t);
	float slope = 0.3 * x;
	float shreds = noise2(vec2(x * 90.0, 2.0 + t * 3.0)) * 0.6 + noise2(vec2(x * 210.0, t * 4.0)) * 0.4;
	float big = noise2(vec2(x * 7.0, 5.0)) - 0.5;
	float low = mix(0.06, 0.62, open) + slope * 1.25 + big * 0.14 + (shreds - 0.5) * mix(0.1, 0.24, open);
	float high = -0.05 - 0.2 * open + x * 0.13 * (1.0 - open) + (shreds - 0.5) * 0.04;
	float white = smoothstep(low, low - 0.02, SCREEN_UV.y) * smoothstep(high, high + 0.015, SCREEN_UV.y);
	float rim = smoothstep(low + 0.05 + 0.08 * shreds, low - 0.005, SCREEN_UV.y) * smoothstep(high - 0.06, high, SCREEN_UV.y);
	float haze = exp(-max(SCREEN_UV.y - low, 0.0) / 0.1) * smoothstep(high - 0.2, high, SCREEN_UV.y);
	vec3 col = magenta.rgb * (rim * 1.9 + haze * 0.18);
	col = mix(col, vec3(6.0, 5.5, 5.9), white);
	// The bar of paler light that crosses the picture.
	float bar = abs(SCREEN_UV.y - 0.02 - 0.3 * x);
	col = mix(col, vec3(1.5, 0.85, 0.95), smoothstep(0.022, 0.012, bar) * white * 0.75);
	ALBEDO = col * gain;
	ALPHA = clamp(max(white, max(rim, haze * 0.8)), 0.0, 1.0) * smoothstep(0.0, 0.1, t) * smoothstep(1.0, 0.8, t);
}
