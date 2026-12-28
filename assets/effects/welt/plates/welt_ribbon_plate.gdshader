shader_type spatial;
// While he gathers: one thin ribbon of hot pink light sweeps in from the left at the height of his coat's hem, is gone,
// and comes once more before the cut. A little of its light lies on the left of the picture.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled, blend_premul_alpha;

#include "welt_plate.gdshaderinc"

uniform vec4 pink : source_color = vec4(1.0, 0.05, 0.42, 1.0);
uniform vec4 violet : source_color = vec4(0.75, 0.12, 0.95, 1.0);
uniform float second_at = 0.8;
uniform float cane_x = 0.345; // where the camera shows the planted cane

// One sweep, `t` seconds after it began. x: the ribbon, y: 1 on its bright upper edge.
vec2 sweep(vec2 uv, float t, float y, float seed) {
	float tip = mix(0.02, 0.43, smoothstep(0.0, 0.16, t));
	float tail = mix(-0.35, 0.42, smoothstep(0.16, 0.46, t));
	float s = clamp((uv.x - tail) / max(tip - tail, 0.01), 0.0, 1.0);
	float middle = y + 0.13 * uv.x + 0.022 * sin(uv.x * 11.0 + seed - t * 5.0) - 0.05 * t;
	float wide = 0.034 * smoothstep(0.0, 0.3, s) * pow(1.0 - s, 0.55);
	float v = (uv.y - middle) / max(wide, 0.0005);
	float strands = noise2(vec2(uv.x * 6.0 - t * 5.0, v * 3.5 + seed));
	float body = smoothstep(1.0, 0.75, abs(v)) * smoothstep(0.12, 0.42, strands + 0.35 * (1.0 - abs(v)));
	body *= step(tail, uv.x) * step(uv.x, tip) * smoothstep(0.0, 0.04, t);
	body *= smoothstep(0.44, 0.38, t);
	return vec2(body, body * smoothstep(-0.2, -0.75, v));
}

void fragment() {
	vec2 one = sweep(SCREEN_UV, age, 0.67, 0.0);
	vec2 two = sweep(SCREEN_UV, age - second_at, 0.72, 4.0);
	float body = max(one.x, two.x);
	vec3 col = mix(pink.rgb * 0.95, vec3(1.0, 0.45, 0.7) * 1.7, max(one.y, two.y)) * body;
	float beat = max(smoothstep(0.0, 0.1, age) * smoothstep(0.5, 0.2, age), smoothstep(second_at, second_at + 0.1, age));
	vec2 from = (SCREEN_UV - vec2(0.12, 0.75)) * vec2(1.6, 1.0);
	col += mix(pink.rgb, violet.rgb, 0.3) * 0.34 * exp(-dot(from, from) / 0.05) * beat;
	// Thin violet lightning that crawls round the planted cane, a new shape every second picture.
	float aspect = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	vec2 p = vec2((SCREEN_UV.x - 0.5) * aspect, SCREEN_UV.y - 0.5);
	float set_ = floor(age * 15.0);
	float on = smoothstep(0.1, 0.2, age) * step(0.25, hash1(set_ + 2.0));
	for (int i = 0; i < 2; i++) {
		float k = float(i);
		float top = 0.5 + 0.16 * hash1(set_ + k * 7.0);
		float side = 0.03 * (hash1(set_ * 3.0 + k) - 0.5);
		vec2 b = bolt(p, place(cane_x + side, top, aspect), place(cane_x - side, top + 0.17, aspect), set_ * 5.0 + k * 11.0, 0.13);
		col += (vec3(1.0, 0.7, 1.0) * line(b.x, 0.0028) * 3.0 + violet.rgb * exp(-b.x / 0.012) * 0.8) * on;
	}
	ALBEDO = col * gain;
	ALPHA = body * 0.9;
	PREMUL_ALPHA_FACTOR = 1.0;
}
