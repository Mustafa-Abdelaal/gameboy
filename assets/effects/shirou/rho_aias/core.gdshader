shader_type spatial;
// The middle of Rho Aias, always facing the camera: the gold aiming ring with its cross, the gold ball with purple rings, the pink bud,
// then the white-gold heart of the open flower and the pulse. Sizes are in radii of the open flower.
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, shadows_disabled, fog_disabled;

uniform vec3 gold : source_color;
uniform vec3 white : source_color;
uniform vec3 ring_colour : source_color;
uniform vec3 bud_colour : source_color;
uniform vec3 side_colour : source_color;   // round the heart when seen from the side
uniform float half_size;     // half the card's width
uniform float side_shift;    // how far the heart sits in front when seen from the side
uniform float brightness;
// set by rho_aias.gd
uniform float aim;           // the aiming ring draws itself
uniform float aim_gone;      // and flies apart
uniform float core;
uniform float rings;
uniform float bud;
uniform float heart;
uniform float pulse;
uniform float age;

varying float side;

void vertex() {
	vec3 axis = normalize((VIEW_MATRIX * vec4(MODEL_MATRIX[2].xyz, 0.0)).xyz);
	vec3 middle = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz;
	side = smoothstep(0.06, 0.45, 1.0 - abs(dot(axis, normalize(middle)))) * heart;
	float size = length(MODEL_MATRIX[0].xyz);
	middle += axis * side_shift * side * size / (half_size * 2.0);
	VERTEX = middle + vec3(VERTEX.xy * size, 0.0);
	MODELVIEW_MATRIX = mat4(1.0);
}

// lays a colour over what is there; colour and light are already multiplied by alpha
void over(inout vec3 lit, inout float alpha, vec3 c, float a) {
	a = clamp(a, 0.0, 1.0);
	lit = mix(lit, c, a);
	alpha = mix(alpha, 1.0, a);
}

float ring(float d, float at, float wide) {
	return 1.0 - smoothstep(wide * 0.35, wide, abs(d - at));
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * half_size;
	float r = length(p);
	float a = atan(p.y, p.x);
	vec3 lit = vec3(0.0);
	float alpha = 0.0;

	// the aiming ring: two strokes and a cross, then it widens and breaks into dashes
	if (aim > 0.0 && aim_gone < 1.0) {
		float at = mix(0.42, 0.56, aim) + 0.55 * aim_gone;
		float dashes = mix(1.0, step(0.55, fract(a * 11.0 / TAU + 0.45 * sin(a * 3.0) + 0.3 * sin(a * 7.0))), smoothstep(0.0, 0.3, aim_gone));
		float drawn = step(fract(a / TAU + 0.1), aim * 1.05);
		float circle = (ring(r, at, 0.013) + 0.55 * ring(r, at * 0.93, 0.009)) * drawn * dashes;
		vec2 q = vec2(p.x * 0.819 - p.y * 0.574, p.x * 0.574 + p.y * 0.819);
		float cross_line = max(exp(-pow(q.x / 0.009, 2.0)), exp(-pow(q.y / 0.009, 2.0)));
		cross_line *= (1.0 - smoothstep(at * 1.1, at * 1.4, r)) * smoothstep(at * 1.2 * aim_gone, at * 1.2 * aim_gone + 0.1, r + 0.1 * (1.0 - aim_gone));
		float there = smoothstep(0.0, 0.3, aim) * (1.0 - aim_gone);
		over(lit, alpha, gold, (exp(-abs(r - at) / 0.05) * 0.4 * dashes * (1.0 - 0.7 * aim_gone) + exp(-min(abs(q.x), abs(q.y)) / 0.03) * 0.25 * (1.0 - smoothstep(at, at * 1.3, r))) * there);
		over(lit, alpha, mix(gold, white, 0.5) * 1.6, max(circle, cross_line) * there);
	}

	// the purple rings: a large one round the ball and four small ones that circle it
	if (rings > 0.0) {
		float big = ring(r, 0.4 + 0.05 * sin(age * 9.0), 0.022) + 0.6 * ring(r, 0.58, 0.01);
		float glow = exp(-abs(r - 0.4) / 0.05) * 0.4;
		for (int i = 0; i < 4; i++) {
			float at = age * 2.4 + float(i) * 1.7;
			float d = length(p - vec2(cos(at), sin(at)) * 0.34);
			big += ring(d, 0.11, 0.022) + ring(d, 0.0, 0.03);
			glow += exp(-abs(d - 0.11) / 0.03) * 0.4;
		}
		over(lit, alpha, ring_colour, glow * rings);
		over(lit, alpha, mix(ring_colour, white, 0.6) * 1.3, big * rings);
	}

	// the pink bud, with pale cracks
	float crack = pow(abs(sin(a * 3.5 + sin(r * 22.0))), 14.0) * (1.0 - smoothstep(0.04, 0.2, r));
	over(lit, alpha, bud_colour, exp(-pow(r / 0.34, 2.0)) * bud * 0.7);
	over(lit, alpha, mix(bud_colour, white * 1.6, clamp(crack + 1.0 - smoothstep(0.0, 0.16, r), 0.0, 1.0)), (1.0 - smoothstep(0.2, 0.25, r)) * bud);

	// the gold ball
	float disc = 1.0 - smoothstep(0.14, 0.16, r);
	over(lit, alpha, gold, exp(-pow(r / 0.24, 2.0)) * core * 0.7);
	over(lit, alpha, mix(gold, white, 0.3 * ring(r, 0.085, 0.03) + 1.0 - smoothstep(0.0, 0.07, r)) * 1.7, disc * core);

	// the heart of the open flower: from the front a wide soft glow, from the side a hot red-gold star
	if (heart > 0.0) {
		float rays = pow(0.5 + 0.5 * sin(a * 14.0 + sin(a * 5.0 + age) * 2.0), 6.0) * exp(-r * 5.0);
		float needles = pow(0.5 + 0.5 * sin(a * 9.0 + sin(a * 4.0) * 3.0 + age * 0.7), 24.0) * exp(-r * 4.0);
		float flare = exp(-abs(p.y) * 110.0) * exp(-r * 2.4);
		over(lit, alpha, side_colour, (exp(-pow(r / 0.3, 2.0)) * 0.75 + needles * 0.6) * heart * side);
		over(lit, alpha, mix(gold, white, 0.6) * 1.5, (rays * 0.5 + flare * 0.35) * heart * heart * (1.0 - 0.85 * side));
		over(lit, alpha, mix(gold, white, 0.3) * 1.5, exp(-pow(r / mix(0.23, 0.14, side), 2.0)) * heart * 0.85);
		over(lit, alpha, white * 2.4, exp(-pow(r / mix(0.115, 0.08, side), 2.0)) * heart);
	}

	// the pulse that says the shield is up
	float wave = ring(r, mix(0.12, 1.1, pulse), 0.04) * sin(pulse * PI);
	over(lit, alpha, mix(bud_colour, white, 0.35) * 2.0, wave * 0.45);
	float cut = 1.0 - smoothstep(half_size * 0.85, half_size, r);
	ALBEDO = lit * brightness * cut;
	ALPHA = alpha * cut;
	PREMUL_ALPHA_FACTOR = 1.0;
}
