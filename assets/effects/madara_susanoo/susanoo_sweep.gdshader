shader_type spatial;
// The great blade going past the lens: a pale blue band, torn at both edges, right across the picture for two or three pictures.
// The sheet hangs before the camera; everything is worked out on the picture itself, so it never shows an edge of its own.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, ambient_light_disabled, fog_disabled, blend_mix;
#include "res://assets/props/madara_susanoo/susanoo_common.gdshaderinc"

instance uniform float age = -1.0;
uniform float seconds = 0.1;
uniform float roll = 0.0;  // degrees the band is turned against level
uniform float from = 0.9;  // where its middle is at the start and at the end, in picture heights from the middle
uniform float to = -0.5;
uniform float wide = 0.34;  // half its width, picture heights
uniform float bow = 0.12;
uniform float torn = 0.20;  // how deep its edges are torn
uniform float own = 0.0;
uniform vec3 pale_color = vec3(0.35, 1.9, 3.4);
uniform vec3 mid_color = vec3(0.02, 0.75, 2.7);
uniform vec3 rag_color = vec3(0.0, 0.14, 2.2);

void fragment() {
	float t = age / seconds;
	if (t < 0.0 || t > 1.0) {
		discard;
	}
	vec2 p = vec2((SCREEN_UV.x - 0.5) * VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 0.5 - SCREEN_UV.y);
	float turn = radians(roll);
	float along = p.x * cos(turn) - p.y * sin(turn);
	float across = p.x * sin(turn) + p.y * cos(turn);
	across += bow * along * along;
	float off = across - mix(from, to, t);
	float side = off > 0.0 ? 1.0 : 2.0;
	float ran = along - t * 1.4;
	float rough = noise3(vec3(ran * 2.6, side * 7.0, own)) * 0.55 + noise3(vec3(ran * 8.0, side * 7.0 + off * 6.0, own + 3.0)) * 0.30
			+ noise3(vec3(ran * 21.0, off * 14.0, own + 5.0)) * 0.15;
	// the side it comes from is torn deeper: rags trail behind the edge
	float depth = torn * (off * sign(from - to) > 0.0 ? 2.0 : 0.8);
	float inside = wide * (1.0 - 0.35 * t) - abs(off) - depth * rough;
	float streak = noise3(vec3(ran * 1.8, off * 26.0, own + 9.0)) * 0.6 + noise3(vec3(ran * 4.0, off * 60.0, own + 11.0)) * 0.4;
	inside = min(inside, (streak + 0.42 - 0.55 * t * t) * 0.3);
	float cover = smoothstep(0.0, 0.012, inside);
	float rags = smoothstep(-0.07, 0.02, inside + 0.05 * streak);
	vec3 band = mix(mid_color, pale_color, smoothstep(0.30, 0.55, streak + 0.25 * (1.0 - abs(off) / wide)));
	ALBEDO = mix(rag_color, band, cover);
	ALPHA = max(cover * 0.96, rags * 0.55);
}
