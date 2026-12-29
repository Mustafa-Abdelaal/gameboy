shader_type spatial;
// The burst at Welt's hand, four drawings in a quarter second: the whole picture smears magenta with a beam across and
// one upright; a dark round shape with a crisp four-pointed star; then flat hot pink light with him still in it, blurred.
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
	vec2 way = rel / max(r, 0.001);
	float smear = 1.0 - smoothstep(0.26, 0.34, t); // first drawing
	float flat_ = smoothstep(0.58, 0.66, t); // third drawing

	// What is there, blurred out of the hand; more in the first and the last drawing.
	float pull = mix(0.05, 0.22, max(smear, flat_ * smoothstep(0.55, 1.0, t)));
	vec3 seen = vec3(0.0);
	for (int i = 0; i < 12; i++) {
		vec2 at = rel * (1.0 - pull * float(i) / 11.0) + place(hand.x, hand.y, aspect);
		seen += texture(screen, vec2(at.x / aspect + 0.5, at.y + 0.5)).rgb / 12.0;
	}
	float bright = dot(seen, vec3(0.4, 0.4, 0.2));

	// 1: magenta smear, a beam across and one upright.
	vec3 one = magenta.rgb * (0.35 + 2.4 * bright) + vec3(0.25, 0.0, 0.2) * fbm(way * 3.0 + r);
	one += mix(magenta.rgb, vec3(1.0, 0.8, 0.95), 0.6) * (exp(-abs(rel.y) / 0.035) * exp(-abs(rel.x) / 0.7) + exp(-abs(rel.x) / 0.03) * exp(-abs(rel.y) / 0.45)) * 3.0;
	one += vec3(1.0, 0.9, 1.0) * exp(-r / 0.07) * 3.0;

	// 2: the dark round shape and the star, pink light round it.
	float round_r = 0.5 + 0.3 * smoothstep(0.3, 0.6, t);
	float rays = fbm(way * 3.6 + vec2(r * 0.6, 2.0));
	float edge = smoothstep(round_r - 0.05, round_r + 0.16, r + (rays - 0.5) * 0.2);
	vec3 two = mix(seen * 0.4, mix(magenta.rgb, vec3(1.0, 0.75, 0.9), rays) * (0.9 + 1.5 * rays), edge);
	vec2 arm = clamp(1.0 - abs(rel) / vec2(0.5, 0.56), 0.0, 1.0);
	float w = 0.026;
	float star = max(smoothstep(w * arm.x * arm.x, w * arm.x * arm.x * 0.5, abs(rel.y)) * step(0.001, arm.x),
			smoothstep(w * arm.y * arm.y, w * arm.y * arm.y * 0.5, abs(rel.x)) * step(0.001, arm.y));
	two += mix(magenta.rgb, vec3(1.0), 0.35) * star * 4.0 + magenta.rgb * exp(-r / 0.06) * 1.3;

	// 3: flat hot pink, he (the only lit thing before the black) is a deep red shape in it; it whitens out of the hand.
	vec3 three = mix(vec3(1.0, 0.1, 0.42) * 1.35, vec3(0.22, 0.0, 0.035), smoothstep(0.004, 0.05, bright) * (1.0 - 0.75 * smoothstep(0.25, 0.7, bright)));
	three += vec3(1.0, 0.7, 0.85) * exp(-r / mix(0.08, 0.55, smoothstep(0.75, 1.0, t))) * mix(0.7, 1.6, smoothstep(0.75, 1.0, t));

	vec3 col = mix(two, one, smear);
	col = mix(col, three, flat_);
	ALBEDO = col * gain;
	ALPHA = smoothstep(0.0, 0.1, t);
}
