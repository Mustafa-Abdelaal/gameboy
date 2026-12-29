// Noise for the drop's own shaders. The shared gfx_noise tears along straight lines on large sheets: its hash magnifies
// tiny rounding differences between two neighbouring cells. This one works with whole numbers, so neighbours always agree.
float drop_hash(vec2 cell) {
	uint n = uint(int(round(cell.x)) + 4096) * 1597334673u ^ uint(int(round(cell.y)) + 4096) * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n & 16777215u) / 16777215.0;
}

float drop_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(drop_hash(i), drop_hash(i + vec2(1.0, 0.0)), f.x), mix(drop_hash(i + vec2(0.0, 1.0)), drop_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// The same, closed around a circle of `period` cells in x.
float drop_ring_noise(vec2 p, float period) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, period);
	float x1 = mod(i.x + 1.0, period);
	return mix(mix(drop_hash(vec2(x0, i.y)), drop_hash(vec2(x1, i.y)), f.x), mix(drop_hash(vec2(x0, i.y + 1.0)), drop_hash(vec2(x1, i.y + 1.0)), f.x), f.y);
}
