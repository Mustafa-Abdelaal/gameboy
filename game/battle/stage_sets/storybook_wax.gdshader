shader_type spatial;
render_mode unshaded, shadows_disabled;
// The giant seal over Alice's storybook (storybook.tscn, "Seal/Wax"): heavy sealing wax with a stamped five-pointed star
// on both sides. The mesh (tools/fx/make_storybook_seal.gd) is only the round cake; star, ring and cracks are drawn here
// as a height, so their edges stay clean at any size. It brings its own light, because the arena is dark while it is
// there: a soft lamp from above, the glow of the book from below. Colours are linear.

instance uniform float heat : instance_index(0) = 0.0;   // 1: still molten and glowing
instance uniform float crack : instance_index(1) = 0.0;  // 0 whole, 1 split all over, light in every split
instance uniform float below : instance_index(2) = 1.0;  // how much light the book still sends up to it

uniform vec3 wax = vec3(0.42, 0.014, 0.03);
uniform vec3 deep = vec3(0.075, 0.002, 0.012);
uniform vec3 gold = vec3(0.95, 0.46, 0.09);
uniform vec3 gold_deep = vec3(0.24, 0.075, 0.014);
uniform vec3 sheen = vec3(1.0, 0.62, 0.45);
uniform vec3 book_light = vec3(1.0, 0.5, 0.2);
uniform vec3 molten = vec3(2.4, 0.75, 0.12);
uniform vec3 split_light = vec3(5.0, 2.7, 0.7);
uniform vec3 lamp_from = vec3(-0.45, 0.75, 0.5);  // in the set's space
uniform float star_size = 0.63;
uniform float star_waist = 0.46;                  // how fat its middle is
uniform float star_high = 0.2;
uniform float ring_at = 0.735;

varying vec3 at;
varying vec3 own_normal;

// Distance to a five-pointed star, below 0 inside (after Inigo Quilez).
float star(vec2 p) {
	const vec2 k1 = vec2(0.809016994, -0.587785252);
	const vec2 k2 = vec2(-0.809016994, -0.587785252);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= star_size;
	vec2 ba = star_waist * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, star_size);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

float lump(vec2 p) {
	return sin(p.x * 7.0 + 1.3 * sin(p.y * 5.0)) * sin(p.y * 6.0 + 1.1 * sin(p.x * 8.0 + 2.0));
}

// The stamped picture: a star with roof-like faces, a ring round it, and the soft lumps of poured wax.
float height(vec2 p) {
	float d = star(p);
	float r = length(p);
	return clamp(-d, 0.0, 1.0) * star_high + 0.016 * smoothstep(0.0, 0.012, -d)
			+ 0.012 * smoothstep(0.022, 0.012, abs(r - ring_at)) + 0.004 * lump(p) * step(0.0, d);
}

vec2 random2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5);
}

// Distance to the nearest edge between the pieces it breaks into.
float split(vec2 p) {
	vec2 cell = floor(p);
	float first = 9.0;
	float second = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			float d = distance(p, c + random2(c));
			second = min(second, max(first, d));
			first = min(first, d);
		}
	}
	return second - first;
}

void vertex() {
	at = VERTEX;
	own_normal = NORMAL;
}

void fragment() {
	vec2 p = at.xz;
	float side = sign(own_normal.y);
	float flat_part = smoothstep(0.8, 0.95, abs(own_normal.y)) * step(length(p), 0.81);
	const vec2 e = vec2(0.004, 0.0);
	vec2 slope = vec2(height(p + e.xy) - height(p - e.xy), height(p + e.yx) - height(p - e.yx)) / (2.0 * e.x);
	vec3 n = normalize(own_normal + vec3(-slope.x, 0.0, -slope.y) * flat_part * 2.6);
	n = normalize(n + 0.10 * vec3(sin(at.z * 23.0 + at.y * 31.0), 0.0, sin(at.x * 21.0 - at.y * 27.0)) * (1.0 - flat_part));
	vec3 wide = normalize((MODEL_MATRIX * vec4(n, 0.0)).xyz);
	vec3 to_eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 lamp = normalize((MODEL_MATRIX * vec4(lamp_from, 0.0)).xyz);

	float is_gold = max(smoothstep(0.004, -0.004, star(p)), smoothstep(0.018, 0.012, abs(length(p) - ring_at))) * flat_part;
	vec3 light_side = mix(wax, gold, is_gold);
	vec3 dark_side = mix(deep, gold_deep, is_gold);
	float lit = smoothstep(-0.25, 0.85, dot(wide, lamp));
	// The book shines up at it: strongest from straight below, and it catches the lower half of the rim.
	float up_light = smoothstep(0.1, 1.0, -wide.y) * below;
	float rake = smoothstep(-0.5, 0.7, dot(wide, normalize(vec3(0.75, -0.35, 0.55))));
	vec3 paint = mix(dark_side, light_side, lit);
	paint += light_side * book_light * up_light * (0.35 + 1.15 * rake);
	float shine = max(dot(wide, normalize(lamp + to_eye)), 0.0);
	paint += sheen * (0.10 * pow(shine, 9.0) + 0.42 * smoothstep(0.55, 1.0, pow(shine, 60.0))) * (0.6 + 0.6 * is_gold);
	paint += wax * 1.3 * pow(1.0 - max(dot(wide, to_eye), 0.0), 3.0);
	paint = mix(paint, molten * (0.35 + 0.65 * lit), heat);

	float edge = split(p * 3.1 + 4.0);
	float reached = smoothstep(length(p) - 0.08, length(p) + 0.02, crack * 1.25 - 0.1);
	float open = 0.01 + 0.075 * crack;
	paint = mix(paint, split_light, smoothstep(open, open * 0.45, edge) * reached * step(0.001, crack));
	paint += split_light * 0.10 * smoothstep(0.35, 0.0, edge) * reached * crack;
	ALBEDO = paint;
}
