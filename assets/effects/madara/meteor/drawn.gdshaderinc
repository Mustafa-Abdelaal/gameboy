// Dust as the anime draws it: two or three flat greys, torn tongues along the edge, dark crumbs in it. For Madara's meteors.

float d_hash(vec2 p) {
	uvec2 n = uvec2(ivec2(floor(p + 0.5)) + 4000);
	uint h = (n.x * 1597334677u) ^ (n.y * 3812015801u);
	h = (h ^ (h >> 15u)) * 2246822519u;
	h ^= h >> 13u;
	return float((h * 3266489917u) >> 8u) / 16777216.0;
}

float d_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(d_hash(i), d_hash(i + vec2(1.0, 0.0)), f.x), mix(d_hash(i + vec2(0.0, 1.0)), d_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// torn points along a line: 0 in the notches, up to 1 at the tips, every point with its own height and lean
float d_points(float along, float row) {
	float here = floor(along);
	float f = fract(along);
	float lean = mix(0.25, 0.75, d_hash(vec2(here, row + 7.0)));
	float up = f < lean ? f / lean : (1.0 - f) / (1.0 - lean);
	return up * mix(0.35, 1.0, d_hash(vec2(here, row)));
}

// angular dark crumbs: 1 inside one. `p` in cells
float d_crumbs(vec2 p, float share) {
	vec2 cell = floor(p);
	float own = d_hash(cell + 31.0);
	vec2 f = fract(p) - 0.5 - (vec2(d_hash(cell + 5.0), d_hash(cell + 9.0)) - 0.5) * 0.5;
	float turn = own * 40.0;
	f = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * f;
	float size = mix(0.06, 0.24, d_hash(cell + 13.0));
	float d = max(max(abs(f.x) * 0.8, abs(f.y) * 1.3), abs(f.x + f.y) * 0.85) - size;
	return step(own, share) * (1.0 - smoothstep(0.0, max(fwidth(p.x) * 1.2, 0.001), d));
}

// A crown of dust that shoots up and outward. at: x -1 to 1 over its half width, y 0 to 1 over its height.
// -> tone (0 shade, 1 light), cover, dark crumb
vec3 d_crown(vec2 at, float age, float row) {
	// the tongues lean outward from a point far under the foot, so they never meet in a star
	vec2 from = vec2(at.x, at.y * 0.95 + 0.75);
	float a = atan(from.x, from.y);
	float r = length(at * vec2(1.0, 1.0));
	float cover = 0.0;
	float tone = 0.0;
	float soft = max(fwidth(r) * 1.3, 0.002);
	for (int i = 0; i < 4; i++) {
		float k = float(i);
		float own = row + k * 17.0;
		float along = a * (4.6 + k * 0.9) + own + (d_noise(vec2(a * 5.0, own + age)) - 0.5) * 0.9 + (d_noise(at * vec2(5.0, 6.0) + own + 0.37) - 0.5) * 1.1;
		float torn = d_points(along, own) * 0.30 + d_points(along * 3.3 + 4.0, own + 3.0) * 0.09 + (d_noise(at * 34.0 + own) - 0.5) * 0.035;
		float edge = (1.0 - 0.20 * k) * (0.70 + torn);
		float on = 1.0 - smoothstep(edge - soft, edge + soft, r);
		// each tongue has a light side and a shade side, with ragged patches in it
		float patch_ = d_noise(at * vec2(3.4, 4.4) + vec2(own, k * 5.0 - age * 0.9)) * 0.7 + d_noise(at * vec2(11.0, 13.0) + own) * 0.3;
		float side = step(0.53, patch_ + (fract(along) - 0.5) * 0.34);
		float mine = mod(k, 2.0) < 0.5 ? 1.0 - side : side * 0.8;
		tone = mix(tone, mine, on);
		cover = max(cover, on);
	}
	float crumb = d_crumbs(at * vec2(7.0, 5.5) * (1.0 / (0.6 + age * 0.35)) + row, 0.20) * step(r, 1.0);
	return vec3(tone, cover, crumb);
}
