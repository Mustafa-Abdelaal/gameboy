shader_type spatial;
// The black hole of Welt's ultimate, seen close: a thin white ring off centre, a sharp crescent with its
// flare at the left, red arcs reaching in, crowds of dark rocks and the enemy glowing yellow, lower right.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

#include "welt_plate.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform vec4 magenta : source_color = vec4(0.9, 0.08, 0.92, 1.0);
uniform vec4 violet : source_color = vec4(0.52, 0.07, 0.7, 1.0);
uniform vec4 enemy_color : source_color = vec4(1.0, 0.84, 0.02, 1.0);
uniform vec2 enemy_at = vec2(0.89, 0.7);
uniform float seconds = 1.5;

// Rocks that fall into the hole on curved ways: cells of a spiral grid that slides inward, faster and faster.
// A cell gets smaller with its distance to the middle, so a rock shrinks as it falls. x: 1 inside a rock, y: light on its edge.
vec2 falling_rocks(vec2 rel, float around, float share, float fallen, float twist, float seed) {
	float r = max(length(rel), 0.002);
	float deep = log(r);
	vec2 g = vec2((atan(rel.y, rel.x) + twist * deep) / TAU * around, deep * around / TAU + fallen);
	vec2 cell = floor(g);
	vec2 hit = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 c = cell + vec2(float(i), float(j));
			vec2 id = vec2(mod(c.x + around * 4.0, around), c.y); // the grid closes behind the hole
			float pick = hash2(id + seed);
			if (pick > share) {
				continue;
			}
			vec2 q = g - c - 0.25 - 0.5 * vec2(hash2(id + seed + 3.1), hash2(id + seed + 5.7));
			vec2 way = normalize(q + 0.0001);
			float a = hash2(id + seed + 9.3) * TAU + age * (3.0 + 5.0 * pick);
			q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * q;
			q.x *= 0.55 + hash2(id + seed + 1.9) * 0.7;
			float d = max(max(abs(q.x), abs(q.y) * 1.25), max(abs(q.x * 0.6 + q.y * 0.8), abs(q.x * 0.75 - q.y * 0.66)) * 1.1);
			float size = 0.14 + 0.34 * hash2(id + seed + 7.7);
			float inside = smoothstep(size, size - 0.04, d);
			float edge = smoothstep(size * 0.45, size, d) * max(-way.y, 0.0); // the side toward the hole is lit
			if (inside > hit.x) {
				hit = vec2(inside, edge * inside);
			}
		}
	}
	return hit;
}

void fragment() {
	float aspect = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	vec2 p = vec2((SCREEN_UV.x - 0.5) * aspect, SCREEN_UV.y - 0.5);
	float t = age / seconds;
	// Everything drifts away from the hole's centre, faster and faster.
	float zoom = 0.86 + 0.34 * t + 1.35 * pow(t, 3.0);
	vec2 centre = place(0.66, 0.245, aspect);
	vec2 rel = (p - centre) / zoom;
	float roll = 0.12 * t + 0.95 * t * t * t; // the whole hole turns as we fall
	rel = mat2(vec2(cos(roll), -sin(roll)), vec2(sin(roll), cos(roll))) * rel;
	float r = length(rel);
	float a = atan(rel.y, rel.x);
	float beat = floor(age * 14.0);
	vec3 col = vec3(0.0);

	// The inner ring: thin, white, broken into pieces.
	float ring_r = 0.35 + (noise2(vec2(a * 3.0 + 9.0, age * 1.5)) - 0.5) * 0.012;
	float gaps = smoothstep(0.3 + 0.12 * t, 0.42 + 0.12 * t, fbm(vec2(a * 3.4 + 2.0, 4.0 + age * 0.6)));
	gaps *= 0.7 + 0.3 * smoothstep(0.35, 0.5, noise2(vec2(a * 26.0, 1.0 + age)));
	float thick = 0.6 + 3.4 * pow(noise2(vec2(a * 1.6 + 3.0, age * 3.2)), 2.0); // the ring swells and thins as it feeds
	float strong = 0.45 + 0.55 * smoothstep(-0.5, 0.8, cos(a - 2.7));
	col += vec3(1.0, 0.86, 1.0) * line(r - ring_r, 0.0028 * thick) * 7.0 * gaps * strong;
	col += vec3(0.9, 0.5, 1.0) * line(r - ring_r * 1.035, 0.0018) * 2.2 * smoothstep(0.5, 0.62, noise2(vec2(a * 9.0, 7.0)));
	col += mix(violet.rgb, magenta.rgb, 0.6) * exp(-abs(r - ring_r) / (0.016 * thick)) * 1.1 * (0.3 + 0.7 * gaps) * strong;

	// The crescent: several thin lines of light, hot at the flare, thinning to the lower right.
	vec2 c2 = (place(0.62, 0.31, aspect) - centre);
	vec2 rel2 = rel - c2;
	float r2 = length(rel2);
	float a2 = atan(rel2.y, rel2.x);
	vec2 flare = place(0.31, 0.25, aspect) - centre;
	float flare_a = atan(flare.y - c2.y, flare.x - c2.x);
	float turn = abs(mod(a2 - flare_a + PI, TAU) - PI);
	float low = step(0.0, sin(flare_a - a2)); // the side that runs down along the picture
	float along = exp(-turn * mix(2.4, 0.85, low)) * smoothstep(2.6, 1.9, turn);
	float wob = (noise2(vec2(a2 * 2.0, age * 0.8)) - 0.5) * 0.02;
	float base_r = 0.565 + wob;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float own = (noise2(vec2(a2 * 3.0 + fi * 11.0, fi)) - 0.5) * 0.012;
		float cut = smoothstep(0.25, 0.5, noise2(vec2(a2 * 7.0 + fi * 5.0, fi * 3.0 + age * 1.5)));
		float w = 0.0026 + 0.0085 * along;
		vec3 tone = mix(magenta.rgb * 1.4, vec3(1.0, 0.8, 1.0), clamp(along * 1.0 - fi * 0.14, 0.0, 1.0));
		col += tone * line(r2 - base_r - fi * 0.026 - own, w) * cut * (0.5 + 9.0 * along) * (1.0 - fi * 0.1);
	}
	float outside = max(r2 - base_r, 0.0);
	float inside = max(base_r - r2, 0.0);
	col += magenta.rgb * exp(-outside / 0.075) * step(base_r, r2) * along * 2.6;
	col += magenta.rgb * exp(-inside / 0.05) * step(r2, base_r) * along * 1.3;
	col += violet.rgb * step(r2, base_r) * step(ring_r, r) * 0.3 * (0.25 + along) * (0.6 + 0.8 * fbm(vec2(a * 2.0, r * 7.0 - age)));

	// The flare: white-hot, with a fan of magenta light to its left.
	vec2 f = rel - flare;
	float fd = length(f);
	float fa = atan(f.y, f.x);
	float rays = fbm(vec2(fa * 5.0, beat * 0.37 + fd * 2.0));
	float left = smoothstep(0.1, -0.7, cos(fa - (flare_a + PI) ) * 1.0);
	col += vec3(1.0, 0.82, 1.0) * exp(-pow(fd / 0.034, 2.0)) * 12.0;
	col += magenta.rgb * exp(-fd / 0.06) * 2.6 * (0.6 + rays);
	col += magenta.rgb * exp(-fd / 0.2) * left * (0.45 + 0.6 * smoothstep(0.35, 0.75, rays)) * 1.4;
	col += vec3(1.0, 0.45, 0.9) * line(f.y + f.x * 0.06, 0.0035) * exp(-abs(f.x) / 0.12) * 3.0;
	// A second, smaller one at the right edge.
	vec2 f3 = rel - (place(0.97, 0.25, aspect) - centre);
	col += (vec3(1.0, 0.7, 0.95) * exp(-pow(length(f3) / 0.012, 2.0)) * 5.0 + magenta.rgb * exp(-length(f3) / 0.03) * 0.9)
			* smoothstep(0.1, 0.25, t);

	// Inside: black, with olive-grey swirls, short white slivers and thin red arcs from the right.
	float in_ring = smoothstep(ring_r, ring_r - 0.05, r);
	float swirl = fbm(vec2(a * 2.0 / TAU * 4.0 + log(r + 0.02) * 2.4, log(r + 0.02) * 5.0 + age * 0.8));
	col += vec3(0.04, 0.038, 0.032) * pow(smoothstep(0.58, 0.82, swirl), 1.6) * in_ring * smoothstep(0.03, 0.14, r);
	float slice = a / TAU * 46.0;
	float id = floor(slice);
	float from_r = 0.08 + 0.42 * hash1(id + 3.0 + floor(age * 5.0 + hash1(id)) * 7.0);
	float sliver = line((fract(slice) - 0.5) * r * TAU / 46.0, 0.0011) * smoothstep(from_r, from_r + 0.01, r)
			* smoothstep(from_r + 0.02 + 0.05 * hash1(id + 9.0), from_r + 0.012, r) * step(0.5, hash1(id + 17.0));
	col += vec3(1.0, 0.9, 1.0) * sliver * 2.4;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		vec2 from = vec2(0.42 - fi * 0.03, (fi - 0.8) * 0.13);
		vec2 to = vec2(0.1 + fi * 0.05, (fi - 1.0) * 0.055 + 0.01);
		if (i == 1) { // one reaches in from the flare
			from = vec2(-0.6, 0.01);
			to = vec2(-0.17, 0.05);
		}
		vec2 b = bolt(rel, from, to, fi * 13.0 + floor(beat / 2.0) * 3.0, 0.075);
		float shine = 1.0 - 0.75 * b.y;
		col += vec3(1.0, 0.12, 0.3) * line(b.x, 0.0026) * 3.6 * shine;
		col += vec3(0.8, 0.02, 0.14) * exp(-b.x / 0.012) * 0.4 * shine;
	}
	// Pink ribbons of light thrown off the ring in the first moments.
	float early = smoothstep(0.35, 0.05, t);
	float sweep = fbm(vec2(a * 1.5 + 5.0, r * 9.0 - age * 3.0));
	col += magenta.rgb * smoothstep(0.62, 0.74, sweep) * step(ring_r, r) * early * 0.35;
	// The way in: a point of light that wakes up at the end.
	col += vec3(1.0, 0.72, 0.5) * (exp(-pow(r / 0.012, 2.0)) * 6.0 + exp(-r / 0.03) * 0.8) * smoothstep(0.65, 1.0, t);
	// Dust.
	float dust = hash2(floor((rel + 3.0) * 210.0));
	col += vec3(0.7, 0.5, 0.9) * step(0.9992, dust) * 0.7;

	// The enemy as the battle draws it, in yellow light. The hole pulls it in: it slides to the ring, turns, gets long
	// and thin and goes out. `enemy_at` is where the camera shows it.
	float pull = smoothstep(0.12, 0.86, t);
	pull *= pull;
	vec2 home = place(enemy_at.x, enemy_at.y, aspect);
	vec2 way_in = normalize(centre - home);
	vec2 now = mix(home, centre, pull) + vec2(-way_in.y, way_in.x) * sin(pull * PI) * 0.16;
	vec2 e = p - now;
	float along_way = dot(e, way_in);
	float across = dot(e, vec2(-way_in.y, way_in.x));
	vec2 from = way_in * along_way / mix(1.0, 0.42, pull) + vec2(-way_in.y, way_in.x) * across / mix(1.0, 0.1, pull);
	from = mix(e, from, smoothstep(0.0, 0.3, pull));
	float turned = 1.9 * pull;
	from = mat2(vec2(cos(turned), -sin(turned)), vec2(sin(turned), cos(turned))) * from;
	float near = smoothstep(0.36, 0.26, length(from)) * smoothstep(1.0, 0.93, pull);
	vec2 at_uv = vec2((home.x + from.x) / aspect + 0.5, home.y + from.y + 0.5);
	float lit = dot(texture(screen, at_uv).rgb, vec3(0.4, 0.4, 0.2));
	float right_of = dot(texture(screen, at_uv + vec2(0.0035, 0.004)).rgb, vec3(0.4, 0.4, 0.2));
	float outline = smoothstep(0.01, 0.07, abs(lit - right_of));
	float grain = 0.6 + 0.5 * fbm(from * 26.0 + age);
	col = mix(col, enemy_color.rgb * (0.12 + 2.6 * smoothstep(0.02, 0.4, lit)) * grain, smoothstep(0.004, 0.03, lit) * near);
	col += (enemy_color.rgb * 2.2 + vec3(0.6, 0.5, 0.3)) * outline * near;
	col += enemy_color.rgb * exp(-dot(e, e) / 0.02) * 0.1 * (1.0 - pull);

	// Rocks race inward on curves: big and few in front, small and many behind.
	float fallen = 1.6 * age + 2.1 * age * age;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float share = (0.3 - fi * 0.05) * smoothstep(ring_r * 0.3, ring_r * 1.25, r);
		vec2 k = falling_rocks(rel, 34.0 - fi * 9.0, share, fallen * (1.0 + fi * 0.3), 1.1, fi * 23.0);
		vec3 stone = vec3(0.012, 0.009, 0.018) + mix(magenta.rgb, vec3(1.0, 0.8, 0.9), 0.35) * k.y * 1.1;
		col = mix(col, stone, k.x);
	}
	// Thin streaks of light on the same curves: how fast it pulls.
	float lane = (a + 1.1 * log(r + 0.002)) / TAU * 60.0;
	float lane_id = floor(lane);
	float run = fract(hash1(lane_id) + (log(r + 0.002) * 0.9 + fallen * 0.32));
	col += mix(magenta.rgb, vec3(1.0, 0.8, 1.0), hash1(lane_id + 4.0)) * step(0.62, hash1(lane_id + 9.0)) * line(fract(lane) - 0.5, 0.09)
			* smoothstep(0.72, 0.98, run) * smoothstep(ring_r * 0.5, ring_r * 1.4, r) * (0.5 + 2.2 * t);
	ALBEDO = col * gain;
	ALPHA = 1.0;
}
