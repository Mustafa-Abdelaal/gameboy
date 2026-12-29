// Smooth noise for the clouds and dust of Madara's meteors. Whole-number maths on purpose: with sin() the graphics card rounds the same
// corner differently in two places, and the clouds fall apart into squares.
float hash(vec3 p) {
	uvec3 n = uvec3(ivec3(round(p)));
	uint h = (n.x * 1597334677u) ^ (n.y * 3812015801u) ^ (n.z * 2798796415u);
	h = (h ^ (h >> 15u)) * 2246822519u;
	h = (h ^ (h >> 13u)) * 3266489917u;
	h ^= h >> 16u;
	return float(h >> 8u) / 16777215.0;
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec2 e = vec2(0.0, 1.0);
	float a = mix(mix(hash(i), hash(i + e.yxx), f.x), mix(hash(i + e.xyx), hash(i + e.yyx), f.x), f.y);
	float b = mix(mix(hash(i + e.xxy), hash(i + e.yxy), f.x), mix(hash(i + e.xyy), hash(i + e.yyy), f.x), f.y);
	return mix(a, b, f.z);
}

// 0 to 1, about 0.5 in the middle
float fbm(vec3 p, int octaves) {
	float total = 0.0;
	float size = 0.5;
	float all = 0.0;
	for (int i = 0; i < octaves; i++) {
		total += noise(p) * size;
		all += size;
		p = p * 2.07 + 13.7;
		size *= 0.52;
	}
	return total / all;
}
