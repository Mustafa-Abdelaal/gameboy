shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The moment two rocks touch: everything is black, only a hint of rock, and a white crack tears down through it.

instance uniform float grown = 1.0;  // how far it has torn: 1 = all the way
uniform vec4 light : source_color = vec4(0.97, 0.97, 0.96, 1.0);
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;

// The crack's lines: from, to (0 to 1 over the picture, y down) and how wide they are at both ends.
const vec4 LINES[11] = vec4[11](vec4(0.47, 0.66, 0.40, 0.36), vec4(0.40, 0.36, 0.33, 0.16), vec4(0.33, 0.16, 0.25, -0.05),
	vec4(0.47, 0.66, 0.55, 0.40), vec4(0.55, 0.40, 0.66, 0.17), vec4(0.66, 0.17, 0.655, -0.05), vec4(0.40, 0.36, 0.20, 0.27),
	vec4(0.20, 0.27, 0.04, 0.33), vec4(0.55, 0.40, 0.76, 0.52), vec4(0.76, 0.52, 0.97, 0.47), vec4(0.47, 0.66, 0.50, 0.93));
const vec2 WIDE[11] = vec2[11](vec2(0.055, 0.030), vec2(0.030, 0.014), vec2(0.014, 0.008), vec2(0.050, 0.018), vec2(0.018, 0.009),
	vec2(0.009, 0.004), vec2(0.010, 0.006), vec2(0.006, 0.001), vec2(0.010, 0.006), vec2(0.006, 0.001), vec2(0.020, 0.0));

float rnd(vec2 p) {
	uvec2 k = uvec2(ivec2(floor(p + 0.5)) + 1000) * uvec2(1597334673u, 3812015801u);  // whole numbers: a sine breaks into squares here
	uint n = (k.x ^ k.y) * 1597334673u;
	return float(n >> 8u) / 16777216.0;
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(rnd(i), rnd(i + vec2(1.0, 0.0)), f.x), mix(rnd(i + vec2(0.0, 1.0)), rnd(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 shape = vec2(1.78, 1.0);
	vec2 p = UV * shape;
	p += (vec2(soft(p * 14.0), soft(p * 14.0 + 40.0)) - 0.5) * 0.07;  // the line wanders
	float torn = (soft(vec2(p.x * 70.0, p.y * 18.0)) - 0.5) * 0.016;  // and its edge is splintered
	float d = 1.0;
	for (int i = 0; i < 11; i++) {
		vec2 a = LINES[i].xy * shape;
		vec2 b = LINES[i].zw * shape;
		float along = clamp(dot(p - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
		float from_heart = distance(mix(a, b, along), vec2(0.47, 0.66) * shape);
		float there = clamp((grown * 1.3 - from_heart) * 5.0, 0.0, 1.0);
		d = min(d, distance(p, mix(a, b, along)) - mix(WIDE[i].x, WIDE[i].y, along) * there + (1.0 - there) * 0.2);
	}
	d += torn;
	float on = 1.0 - smoothstep(0.0, 0.004, d);
	float glow = exp(-max(d, 0.0) * 26.0) * 0.45;
	float rock = texture(stone, UV * vec2(1.4, 0.8)).r;
	ALBEDO = mix(vec3(rock * rock) * (0.03 + 0.5 * exp(-max(d, 0.0) * 7.0)) * 0.5 + light.rgb * glow, light.rgb, on);
}
