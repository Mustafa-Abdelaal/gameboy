// Shared parts of Welt's painted plates: pictures drawn over the whole screen in screen places, so a shot
// matches the reference film whatever the lens. Used by the shaders in this folder.
// `age` = seconds since the plate appeared (an AnimationPlayer in the scene drives it).

instance uniform float age = 0.0;
// 0 = over everything. More = stands this many metres in front of the camera, things nearer cover it.
uniform float plate_metres = 0.0;
uniform float gain = 1.0;

void vertex() {
	float depth = 1.0;
	if (plate_metres > 0.0) {
		vec4 far_point = PROJECTION_MATRIX * vec4(0.0, 0.0, -plate_metres, 1.0);
		depth = far_point.z / far_point.w;
	}
	POSITION = vec4(VERTEX.xy * 2.0, depth, 1.0);
}

float hash1(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float hash2(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x),
			mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	return noise2(p) * 0.55 + noise2(p * 2.13 + 7.1) * 0.3 + noise2(p * 4.4 + 3.7) * 0.15;
}

// A place in the picture (0..1 from the left, 0..1 from the top) in units of the picture's height.
vec2 place(float x, float y, float aspect) {
	return vec2((x - 0.5) * aspect, y - 0.5);
}

// A soft line of light around distance 0.
float line(float d, float w) {
	d /= w;
	return exp(-d * d);
}

// Distance to a jagged lightning path from a to b. x: distance, y: 0..1 along it.
vec2 bolt(vec2 p, vec2 a, vec2 b, float seed, float jag) {
	vec2 d = b - a;
	float len = length(d);
	vec2 dir = d / len;
	float u = dot(p - a, dir);
	float v = dot(p - a, vec2(-dir.y, dir.x));
	float t = clamp(u / len, 0.0, 1.0);
	// Straight pieces with sharp corners, twice, the second one finer.
	float s = t * len * 7.0;
	float off = mix(hash1(floor(s) + seed), hash1(floor(s) + 1.0 + seed), fract(s)) - 0.5;
	s = t * len * 26.0;
	off += (mix(hash1(floor(s) + seed + 31.0), hash1(floor(s) + 32.0 + seed), fract(s)) - 0.5) * 0.35;
	off *= jag * smoothstep(0.0, 0.12, t) * smoothstep(1.0, 0.88, t);
	float over = max(max(-u, u - len), 0.0);
	return vec2(length(vec2(v - off, over)), t);
}
