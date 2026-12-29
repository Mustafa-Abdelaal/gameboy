shader_type spatial;
// One slash cuts the black hole open. Over everything: black, a thin circle left from the hole, and across it from
// lower left to upper right a cut that tears wider: a white-pink line, below it a ragged band of magenta light with
// broken rock inside, sparks thrown off it. The picture trembles a little after the blow.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

#include "welt_plate.gdshaderinc"

uniform vec4 magenta : source_color = vec4(1.0, 0.05, 0.62, 1.0);
uniform vec4 rose : source_color = vec4(1.0, 0.42, 0.68, 1.0);
uniform float seconds = 0.92;

void fragment() {
	float aspect = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	vec2 p = vec2((SCREEN_UV.x - 0.5) * aspect, SCREEN_UV.y - 0.5);
	float t = age / seconds;
	float beat = floor(age * 30.0);
	p += (vec2(hash1(beat), hash1(beat + 7.0)) - 0.5) * (0.03 * exp(-age / 0.1) + 0.0045);
	p /= 1.0 + 0.14 * t + 0.05 * exp(-age / 0.05); // still falling a little closer
	vec3 col = vec3(0.0);

	// Along the cut (u, 0 in the middle) and across it (v, above it is negative).
	vec2 dir = normalize(vec2(1.0, -0.52));
	vec2 middle = place(0.53, 0.5, aspect);
	float u = dot(p - middle, dir);
	float v = dot(p - middle, vec2(-dir.y, dir.x));
	float shot = smoothstep(0.0, 0.05, age); // the line runs across the picture in 3 pictures
	float front = mix(-1.3, 1.5, shot);
	float ran = smoothstep(front, front - 0.12, u);
	float open = 1.0 - exp(-max(age - 0.035, 0.0) / 0.12);
	open += 0.35 * smoothstep(0.55, 1.0, t);

	// Two torn edges: steps of broken stone, then fine shreds. Each side has its own.
	float chunk = floor(u * 11.0 + noise2(vec2(u * 5.0, 1.0)) * 1.5);
	float low_tear = (hash1(chunk + 3.0) - 0.35) * 0.075 + (noise2(vec2(u * 34.0, 4.0 + age * 0.7)) - 0.5) * 0.05 + (noise2(vec2(u * 95.0, 9.0)) - 0.5) * 0.02;
	float top_tear = (noise2(vec2(u * 26.0, 21.0 + age * 0.5)) - 0.5) * 0.018;
	float belly = exp(-pow((u + 0.12) / 0.62, 2.0)); // widest left of the middle, both ends run out thin
	float low_edge = (0.012 + 0.16 * belly + low_tear * (0.35 + belly)) * open;
	float top_edge = -(0.006 + 0.016 * belly) * open + top_tear * open;
	float band = smoothstep(low_edge, low_edge - 0.006, v) * smoothstep(top_edge, top_edge + 0.004, v) * ran;
	float depth = clamp(v / max(low_edge, 0.004), 0.0, 1.0);
	vec3 light = mix(vec3(1.0, 0.86, 0.93) * 3.4, rose.rgb * 1.9, smoothstep(0.0, 0.22, depth));
	light = mix(light, magenta.rgb * 1.15, smoothstep(0.2, 0.75, depth));
	light *= 0.72 + 0.65 * fbm(vec2(u * 5.0 - age * 1.4, v * 30.0));
	// Broken rock inside: dark pieces that turn slowly, thicker toward the lower edge.
	vec2 g = vec2(u * 21.0 - age * 0.9, v * 24.0 + age * 0.35);
	vec2 cell = floor(g);
	float rock = 0.0;
	float lit = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 c = cell + vec2(float(i), float(j));
			float pick = hash2(c + 11.0);
			vec2 q = g - c - vec2(hash2(c + 2.0), hash2(c + 5.0));
			float ang = pick * TAU + age * (pick - 0.5) * 3.0;
			vec2 z = mat2(vec2(cos(ang), sin(ang)), vec2(-sin(ang), cos(ang))) * q;
			float d = max(max(abs(z.x) * 1.3, abs(z.y)), abs(z.x * 0.7 + z.y * 0.75));
			float size = (0.12 + 0.42 * hash2(c + 8.0)) * step(pick, 0.2 + 0.5 * depth);
			float is_in = smoothstep(size, size - 0.05, d) * step(0.01, size);
			rock = max(rock, is_in);
			lit = max(lit, is_in * smoothstep(size * 0.5, size, d) * step(q.y, 0.0));
		}
	}
	light = mix(light, vec3(0.05, 0.006, 0.035) + rose.rgb * lit * 0.5, rock * smoothstep(0.1, 0.3, depth));
	col = mix(col, light, band);

	// The line itself, white-hot, breaking into pieces toward its ends; its glow on the dark.
	float line_gap = smoothstep(0.26, 0.4, noise2(vec2(u * 9.0, 2.0)) + 0.5 * belly);
	float line_w = 0.0035 + 0.012 * exp(-age / 0.06) + 0.0025 * belly;
	col += vec3(1.0, 0.88, 0.95) * line(v - top_edge, line_w) * 8.0 * ran * line_gap;
	col += magenta.rgb * exp(-max(-(v - top_edge), 0.0) / 0.035) * step(v, top_edge) * 0.5 * ran * (0.4 + belly);
	col += magenta.rgb * exp(-max(v - low_edge, 0.0) / 0.045) * step(low_edge, v) * 0.42 * ran * belly;

	// Sparks: short strokes thrown off both sides, slowing down.
	for (int i = 0; i < 26; i++) {
		float fi = float(i);
		float side = hash1(fi + 40.0) < 0.35 ? -1.0 : 1.0;
		vec2 from = vec2((hash1(fi) - 0.5) * 1.5, 0.0);
		vec2 way = normalize(vec2(0.35 + hash1(fi + 13.0) * 0.9, side * (0.3 + hash1(fi + 21.0))));
		float gone = (0.16 + 0.5 * hash1(fi + 5.0)) * (1.0 - exp(-max(age - 0.04, 0.0) / 0.22));
		vec2 q = vec2(u, v) - from - way * gone;
		float lengthwise = dot(q, way);
		float sideways = dot(q, vec2(-way.y, way.x));
		float long_ = 0.008 + 0.05 * exp(-age / 0.12);
		col += mix(magenta.rgb, vec3(1.0, 0.85, 0.9), hash1(fi + 60.0)) * line(sideways, 0.0016) * line(lengthwise, long_) * 5.0
				* smoothstep(0.03, 0.06, age) * smoothstep(0.35 + 0.6 * hash1(fi + 70.0), 0.1, t);
	}

	// What is left of the ring: a thin circle, and one sharp star where the cut crosses it.
	float r = length(p - place(0.55, 0.5, aspect));
	float ring_gap = smoothstep(0.35, 0.5, noise2(vec2(atan(p.y, p.x - 0.09) * 4.0, 3.0)));
	col += vec3(0.95, 0.8, 0.95) * line(r - 0.47 - 0.05 * t, 0.0013) * 0.9 * ring_gap * shot;
	vec2 s = p - middle - dir * 0.46 - vec2(0.0, -0.002);
	float twinkle = 0.6 + 0.4 * sin(age * 40.0);
	col += vec3(1.0, 0.85, 0.95) * (line(s.y, 0.0022) * exp(-abs(s.x) / 0.05) + line(s.x, 0.0022) * exp(-abs(s.y) / 0.05)) * 6.0 * twinkle * shot;
	// Grey strokes in the corners, running outward.
	float a = atan(p.y, p.x);
	float ray = step(0.8, hash1(floor(a * 38.0))) * line(fract(a * 38.0) - 0.5, 0.16);
	col += vec3(0.32, 0.27, 0.33) * ray * smoothstep(0.55, 0.95, length(p) + 0.12 * noise2(vec2(a * 50.0, age * 9.0))) * 0.7;
	// The blow itself: one bright picture along the line. At the end the light behind the cut swells: that light is
	// behind him in the next shot.
	col += rose.rgb * exp(-abs(v) / 0.12) * exp(-age / 0.045) * 1.6 * ran;
	col += vec3(1.0, 0.8, 0.9) * exp(-abs(v - 0.02) / (0.02 + 0.3 * smoothstep(0.8, 1.0, t))) * smoothstep(0.82, 1.0, t) * 3.0;
	ALBEDO = col * gain;
	ALPHA = 1.0;
}
