shader_type spatial;
// The burst at Welt's hand: a dark round shape with a crisp four-pointed magenta star, and hot pink
// light streaming in from the edges of the picture. Shows him and his cane dimly through the dark.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

#include "welt_plate.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform vec4 magenta : source_color = vec4(1.0, 0.03, 0.62, 1.0);
uniform vec2 hand = vec2(0.6, 0.485);
uniform float seconds = 0.25;

void fragment() {
	float aspect = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	vec2 p = vec2((SCREEN_UV.x - 0.5) * aspect, SCREEN_UV.y - 0.5);
	vec2 rel = p - place(hand.x, hand.y, aspect);
	float t = age / seconds;
	float r = length(rel);
	float a = atan(rel.y, rel.x);
	float first = smoothstep(0.42, 0.1, t);
	vec3 seen = texture(screen, SCREEN_UV).rgb;
	// Rays: smooth and wide, blurred along their length, colours a little apart.
	vec3 rays;
	for (int c = 0; c < 3; c++) {
		float ac = a + (float(c) - 1.0) * 0.02;
		rays[c] = fbm(vec2(ac * 5.0, 2.0 + r * 0.5)) * 0.85 + 0.15 * noise2(vec2(ac * 19.0, 1.0));
	}
	float round_r = mix(0.46, 0.74, smoothstep(0.0, 0.45, t));
	float edge = smoothstep(round_r - 0.03, round_r + 0.2 - 0.1 * t, r + (rays.g - 0.5) * 0.26);
	vec3 hot = mix(vec3(1.0, 0.1, 0.24), vec3(1.0, 0.38, 0.55), smoothstep(0.45, 0.85, rays.r)) * (0.8 + 1.9 * rays);
	hot += vec3(1.6, 0.5, 0.8) * first * rays;
	vec3 dark = seen * 0.55 + vec3(0.012, 0.002, 0.016);
	dark += vec3(0.8, 0.01, 0.12) * exp(-abs(r - round_r) / 0.05) * 0.5;
	vec3 col = mix(dark, hot, edge);
	// The star, sharp to its tips.
	vec2 len = vec2(0.5, 0.56) * mix(0.55, 1.0, smoothstep(0.0, 0.3, t));
	vec2 arm = clamp(1.0 - abs(rel) / len, 0.0, 1.0);
	float w = 0.03 * smoothstep(1.0, 0.6, t);
	float star = max(smoothstep(w * arm.x * arm.x, w * arm.x * arm.x * 0.5, abs(rel.y)) * step(0.001, arm.x),
			smoothstep(w * arm.y * arm.y, w * arm.y * arm.y * 0.5, abs(rel.x)) * step(0.001, arm.y));
	col += magenta.rgb * star * 5.0;
	col += vec3(1.0, 0.5, 0.95) * exp(-pow(r / 0.02, 2.0)) * 6.0;
	col += magenta.rgb * exp(-r / 0.06) * 1.3;
	ALBEDO = col * gain;
	ALPHA = smoothstep(0.0, 0.08, t) * smoothstep(1.0, 0.72, t);
}
