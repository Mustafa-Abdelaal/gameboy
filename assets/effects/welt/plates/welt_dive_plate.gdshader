shader_type spatial;
// The fall into the black hole: a small torn point of fire grows into a white flame that pours to the
// upper right, thin streaks race out of it, red, green and blue pulled apart; then everything is white.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

#include "welt_plate.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform vec4 magenta : source_color = vec4(1.0, 0.07, 0.55, 1.0);
uniform vec4 violet : source_color = vec4(0.52, 0.07, 0.7, 1.0);
uniform float white_at = 0.95; // seconds: the fire has filled the picture

// Thin streaks around the point, running outward. q: angle and distance.
float streaks(float a, float r, float cells, float share, float seed, float speed, float width) {
	float s = a / TAU * cells;
	float id = floor(s);
	float h = hash1(id + seed);
	if (h > share) {
		return 0.0;
	}
	float side = abs(fract(s) - 0.3 - 0.4 * hash1(id + seed + 4.0)) * TAU / cells;
	float run = fract(hash1(id + seed + 8.0) + age * speed * (0.6 + 0.8 * hash1(id + seed + 2.0)));
	float head = 0.05 + run * 1.9;
	float tail = head * 0.35;
	return smoothstep(width, width * 0.25, side) * smoothstep(tail, head, r) * smoothstep(head + 0.04, head, r)
			* smoothstep(0.0, 0.15, run);
}

float ring_piece(vec2 rel, float at, float w) {
	vec2 way = normalize(rel + 0.0001); // the direction itself, not its angle: an angle jumps at the left and leaves a hard edge
	float r = length(rel * vec2(1.0, 0.72));
	float wob = (noise2(way * 4.0 + 2.0) - 0.5) * 0.06;
	return line(r - at - wob, w) * smoothstep(0.42, 0.55, noise2(way * 4.0 + 13.0)) * smoothstep(0.02, 0.32, -rel.x);
}

void fragment() {
	float aspect = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	vec2 p = vec2((SCREEN_UV.x - 0.5) * aspect, SCREEN_UV.y - 0.5);
	float fall = smoothstep(0.55, 0.92, age);
	vec2 point = mix(place(0.66, 0.255, aspect), place(0.605, 0.5, aspect), fall);
	vec2 rel = p - point;
	float r = length(rel);
	float a = atan(rel.y, rel.x);
	float split = 0.004 + 0.012 * smoothstep(0.0, 0.5, age);
	vec3 col = vec3(0.0);

	// Dim blue and grey veils, stretched out of the point.
	float veil = fbm(rel / max(r, 0.001) * 5.0 + log(r + 0.05) * 0.9 - age * 3.0);
	col += vec3(0.05, 0.06, 0.13) * smoothstep(0.45, 0.85, veil) * smoothstep(0.08, 0.5, r);
	float up_right = smoothstep(1.15, 0.1, abs(a + 0.5));
	float strand = fbm(vec2(a * 16.0 + sin(r * 5.0) * 0.8, r * 1.2 - age * 1.5));
	col += vec3(0.42, 0.4, 0.38) * smoothstep(0.56, 0.72, strand) * up_right * smoothstep(0.03, 0.2, r)
			* smoothstep(0.75, 0.35, age) * 0.5;

	// Streaks, the three colours a little apart.
	for (int c = 0; c < 3; c++) {
		float ac = a + (float(c) - 1.0) * split * smoothstep(0.1, 0.7, r);
		float white = streaks(ac, r, 74.0, 0.26, 3.0, 2.4, 0.0045);
		float red = streaks(ac, r, 46.0, 0.24, 41.0, 1.9, 0.006);
		float vio = streaks(ac, r, 58.0, 0.28, 77.0, 2.1, 0.006);
		float wide = streaks(ac, r, 24.0, 0.55, 15.0, 1.4, 0.05);
		vec3 sum = vec3(0.9, 0.8, 1.0) * white * 1.1 + vec3(1.0, 0.05, 0.25) * red * 1.3
				+ vec3(0.55, 0.2, 1.0) * vio * 1.2 + vec3(0.012, 0.012, 0.03) * wide;
		col[c] += sum[c];
	}
	// Red and magenta lightning that runs out of the point at first.
	float early = smoothstep(0.62, 0.3, age);
	vec2 b = bolt(rel, vec2(-0.02, 0.0), vec2(-0.09, -0.62), floor(age * 12.0), 0.05);
	vec2 b2 = bolt(rel, vec2(-0.03, 0.05), vec2(0.13, 0.95), 5.0 + floor(age * 12.0), 0.06);
	vec2 b3 = bolt(rel, vec2(-0.03, 0.05), vec2(-0.3, 0.3), 9.0 + floor(age * 12.0), 0.07);
	col += (vec3(1.0, 0.35, 0.7) * (line(b.x, 0.0024) + line(b2.x, 0.002) + line(b3.x, 0.0018)) * 4.0
			+ vec3(1.0, 0.02, 0.35) * (exp(-b.x / 0.02) + exp(-b2.x / 0.015)) * 0.6) * early;

	// Pieces of the ring fly past at the left, with a violet field between them.
	float gone = smoothstep(0.42, 0.2, age);
	float at = 0.56 + age * 1.5 + age * age * 1.2;
	col.r += ring_piece(rel, at + split * 2.5, 0.014) * 3.5 * gone;
	col.g += ring_piece(rel, at, 0.011) * 2.6 * gone;
	col.b += ring_piece(rel, at - split * 2.5, 0.016) * 3.8 * gone;
	col += violet.rgb * smoothstep(at, at - 0.3, r) * smoothstep(0.1, -0.7, rel.x) * 0.26 * gone;
	// The enemy, last seen as broken yellow light.
	for (int c = 0; c < 3; c++) {
		vec2 look = SCREEN_UV - (point / vec2(aspect, 1.0) + 0.5);
		look = look * (0.92 - age * 0.9 + float(c) * split * 2.0) + point / vec2(aspect, 1.0) + 0.5;
		look.y += (noise2(vec2(look.y * 60.0, 1.0)) - 0.5) * 0.02;
		vec3 seen = texture(screen, clamp(look, vec2(0.0), vec2(1.0))).rgb;
		float lit = smoothstep(0.01, 0.12, dot(seen, vec3(0.4, 0.4, 0.2)));
		float bars = smoothstep(0.35, 0.6, noise2(vec2(look.x * 9.0, look.y * 40.0)));
		float there = smoothstep(0.72, 0.8, SCREEN_UV.x) * smoothstep(0.42, 0.5, SCREEN_UV.y) * smoothstep(0.5, 0.3, age);
		col[c] += vec3(1.0, 0.75, 0.06)[c] * lit * bars * there * 5.0;
	}

	// Broken yellow bars where it was, thrown outward.
	for (int c = 0; c < 3; c++) {
		vec2 e = p - place(0.89 + age * 0.12 + (float(c) - 1.0) * split * 1.2, 0.66 + age * 0.12, aspect);
		e.y += e.x * 0.35;
		float bars = smoothstep(0.48, 0.62, fbm(vec2(e.x * 5.0 + 3.0, e.y * 34.0 + floor(age * 15.0))));
		col[c] += vec3(1.0, 0.86, 0.02)[c] * bars * exp(-dot(e * vec2(1.0, 2.2), e * vec2(1.0, 2.2)) / 0.02)
				* smoothstep(0.45, 0.25, age) * 3.5;
	}

	// The fire. u runs up and to the right, v across it.
	float grow = smoothstep(0.3, 0.92, age);
	float lean = mix(-1.0, -1.15, grow);
	vec2 dir = vec2(cos(lean), sin(lean));
	float u = dot(rel, dir);
	float v = dot(rel, vec2(-dir.y, dir.x));
	float torn = (fbm(vec2(v * 9.0 / (abs(u) + 0.15), u * 3.5 - age * 7.0)) - 0.5);
	float reach = mix(0.03, 2.2, pow(grow, 1.7));
	float half_width = mix(0.012, 0.05, grow) + max(u, 0.0) * mix(0.32, 1.05, grow) * (1.0 + torn * 1.1);
	float body = 1.0 - abs(v) / half_width;
	float heat = smoothstep(0.0, 0.75, body) * smoothstep(-0.02, 0.03, u) * smoothstep(reach, reach * 0.35, u);
	float halo = exp(-max(abs(v) - half_width * 0.75, 0.0) / mix(0.02, 0.2, grow)) * smoothstep(-0.25 * grow - 0.02, 0.1, u)
			* smoothstep(reach * 1.2, reach * 0.3, u);
	float spot = exp(-pow(r / mix(0.016, 0.05, grow), 2.0));
	float star = max(line(rel.y + rel.x * 0.25, 0.0035) * exp(-abs(rel.x) / 0.022), line(rel.x - rel.y * 0.25, 0.0035) * exp(-abs(rel.y) / 0.03));
	col += vec3(1.0, 0.15, 0.03) * halo * (0.3 + 0.45 * grow) * (0.75 + torn);
	col += vec3(1.0, 0.42, 0.12) * pow(halo, 2.5) * 1.5 * grow;
	col += vec3(1.0, 0.78, 0.5) * heat * mix(4.0, 11.0, grow);
	col += vec3(1.0, 0.85, 0.7) * (spot * 9.0 + star * 7.0);
	col += vec3(1.0, 0.25, 0.05) * exp(-r / mix(0.022, 0.09, grow)) * 1.3;

	// White takes over from above; brown streaks are the last dark thing left, below.
	float flood = smoothstep(white_at - 0.06, white_at + 0.03, age);
	float brown = fbm(vec2(a * 6.5 + 2.0, log(r + 0.03) * 0.7 - age * 2.0));
	float dark = smoothstep(0.5, 0.62, brown) * smoothstep(0.03, 0.3, r) * smoothstep(-0.25, 0.1, rel.y)
			* smoothstep(white_at + 0.16, white_at + 0.02, age);
	vec3 pale = mix(vec3(6.0, 5.6, 5.4), vec3(0.95, 0.62, 0.5), smoothstep(-0.1, 0.35, rel.y) * smoothstep(white_at + 0.12, white_at, age));
	pale = mix(pale, vec3(0.05, 0.012, 0.006), dark);
	float last = smoothstep(0.62, 0.7, fbm(vec2(a * 9.0, 3.0))) * smoothstep(0.35, 0.8, r) * smoothstep(0.1, 0.4, rel.y);
	pale *= 1.0 - 0.85 * last * smoothstep(white_at + 0.4, white_at + 0.15, age);
	col = mix(col, pale, flood);
	ALBEDO = col * gain;
	ALPHA = 1.0;
}
