shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The moment two rocks touch: the picture is black and one jagged white crack tears across it from the middle.

instance uniform float grown = 1.0;  // how far it has torn, 1 = from edge to edge
uniform vec4 light : source_color = vec4(0.93, 0.95, 1.0, 1.0);
uniform vec4 dark : source_color = vec4(0.004, 0.004, 0.006, 1.0);

float rnd(float n) {
	return fract(sin(n * 91.7) * 4375.5);
}

// A broken line through points at random heights.
float jag(float x, float steps, float seed) {
	float at = x * steps;
	return mix(rnd(floor(at) + seed), rnd(floor(at) + 1.0 + seed), fract(at)) - 0.5;
}

float line(float x, float y, float middle, float wide) {
	return 1.0 - smoothstep(wide, wide + 0.003, abs(y - middle));
}

void fragment() {
	vec2 p = UV - vec2(0.5);
	float path = p.x * 0.10 + jag(UV.x, 9.0, 3.0) * 0.16 + jag(UV.x, 27.0, 11.0) * 0.05;
	float left = clamp(1.0 - abs(p.x) / (0.52 * grown), 0.0, 1.0);
	float on = line(p.x, p.y, path, 0.026 * left * (1.0 + jag(UV.x, 27.0, 5.0))) * step(0.001, left);
	for (int i = 0; i < 7; i++) {  // the thin side cracks
		float n = float(i);
		float from = (rnd(n + 20.0) - 0.5) * 0.7;
		float way = (rnd(n + 40.0) - 0.5) > 0.0 ? 1.0 : -1.0;
		float gone = (p.x - from) * (rnd(n + 60.0) > 0.5 ? 1.0 : -1.0);
		float reach = (0.08 + 0.16 * rnd(n + 80.0)) * grown;
		float start = from * 0.10 + jag(from + 0.5, 9.0, 3.0) * 0.16 + jag(from + 0.5, 27.0, 11.0) * 0.05;
		float side = start + way * gone * (0.8 + rnd(n)) + jag(UV.x, 41.0, n * 7.0) * 0.03;
		on = max(on, line(p.x, p.y, side, 0.007 * clamp(1.0 - gone / reach, 0.0, 1.0)) * step(0.0, gone) * step(gone, reach) * step(abs(from), 0.5 * grown));
	}
	ALBEDO = mix(dark.rgb, light.rgb, on);
}
