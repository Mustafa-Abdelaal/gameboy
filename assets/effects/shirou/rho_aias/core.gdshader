shader_type spatial;
// The middle of Rho Aias, always facing the camera: the gold spark, the core with its purple rings, the pink bud, then the
// white-gold glow of the open flower and the pulse.
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec3 gold : source_color;
uniform vec3 white : source_color;
uniform vec3 ring_colour : source_color;
uniform vec3 bud_colour : source_color;
uniform float glow_size;     // of the card, 0..1
uniform float brightness;
// set by rho_aias.gd
uniform float spark;
uniform float core;
uniform float rings;
uniform float bud;
uniform float heart;
uniform float pulse;
uniform float age;

void vertex() {
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX[0] *= scale.x;
	MODELVIEW_MATRIX[1] *= scale.y;
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void add(inout vec3 colour, inout float alpha, vec3 c, float a) {
	a = clamp(a, 0.0, 1.0);
	float total = a + alpha * (1.0 - a);
	if (total > 0.0001) {
		colour = (c * a + colour * alpha * (1.0 - a)) / total;
	}
	alpha = total;
}

float ring(float d, float at, float wide) {
	return 1.0 - smoothstep(wide * 0.4, wide, abs(d - at));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	vec3 colour = ring_colour;
	float alpha = 0.0;
	// the purple rings: a large one round the core and four small ones that circle it
	float big = ring(r, 0.5 + 0.06 * sin(age * 9.0), 0.04) + 0.6 * ring(r, 0.72, 0.012);
	for (int i = 0; i < 4; i++) {
		float at = age * 2.4 + float(i) * 1.7;
		vec2 c = vec2(cos(at), sin(at)) * 0.42;
		big += ring(length(p - c), 0.13, 0.035) + ring(length(p - c), 0.02, 0.02);
	}
	add(colour, alpha, ring_colour * 1.3, big * rings);
	// the pink bud, with pale cracks
	float crack = pow(abs(sin(a * 4.0 + sin(r * 22.0))), 14.0) * (1.0 - smoothstep(0.05, 0.27, r));
	add(colour, alpha, mix(bud_colour, white, crack + 1.0 - smoothstep(0.0, 0.17, r)), (1.0 - smoothstep(0.24, 0.31, r)) * bud);
	add(colour, alpha, bud_colour, exp(-pow(r / 0.42, 2.0)) * bud * 0.6);
	// the gold core
	float disc = 1.0 - smoothstep(0.17, 0.2, r);
	add(colour, alpha, mix(gold, white, 0.35 * ring(r, 0.1, 0.035) + 1.0 - smoothstep(0.0, 0.07, r)) * 1.25, disc * core);
	add(colour, alpha, gold, exp(-pow(r / 0.3, 2.0)) * core * 0.65);
	// the first spark and the rays of the open heart
	float cross_ray = exp(-abs(p.y) * 90.0) * exp(-r * 3.0) + exp(-abs(p.x) * 90.0) * exp(-r * 3.0);
	float rays = pow(0.5 + 0.5 * sin(a * 14.0 + sin(a * 5.0 + age) * 2.0), 6.0) * exp(-r * 4.5);
	add(colour, alpha, white * 1.3, cross_ray * max(spark * (1.0 - core), heart * 0.5));
	add(colour, alpha, mix(gold, white, 0.5), rays * heart * 0.8);
	add(colour, alpha, mix(gold, white, 0.4), exp(-pow(r / 0.25, 2.0)) * heart * 0.95);
	add(colour, alpha, white * 1.3, exp(-pow(r / 0.11, 2.0)) * max(heart, spark * 0.9 * (1.0 - bud)));
	// the pulse that says the shield is up
	float wave = ring(r, mix(0.15, 0.98, pulse), 0.05) * sin(pulse * PI);
	add(colour, alpha, mix(ring_colour, white, 0.55), wave * 0.75);
	ALBEDO = colour * brightness;
	ALPHA = alpha * (1.0 - smoothstep(0.85, 1.0, r));
}
