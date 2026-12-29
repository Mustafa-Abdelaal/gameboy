shader_type spatial;
// The seven petals of Rho Aias (petals.glb). Mixed (not added) over what is behind, so it reads in daylight.
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec3 body_colour : source_color;
uniform vec3 edge_colour : source_color;
uniform vec3 shadow_colour : source_color;
uniform vec3 heart_colour : source_color;
uniform float body_alpha;
uniform float edge_width;    // in radii
uniform float cup;           // how far the tips bend towards the enemy, in radii
uniform float twist;         // radians a petal is wound at the start of the opening
uniform float turn;          // radians the whole flower turns while it opens
uniform float brightness;
// set by rho_aias.gd
uniform float unwind;
uniform float pulse;
uniform float broken;
uniform float age;

varying vec2 flat_at;
varying float shard;

vec2 turned(vec2 p, float a) {
	return vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
}

void vertex() {
	float u = unwind * unwind * (3.0 - 2.0 * unwind);
	shard = COLOR.b;
	flat_at = VERTEX.xy;
	vec2 p = VERTEX.xy;
	float z = 0.0;
	if (broken > 0.0) {
		float b = 1.0 - (1.0 - broken) * (1.0 - broken);
		vec2 out_way = normalize(UV2 + vec2(0.0001));
		p = UV2 + turned(p - UV2, (shard - 0.5) * 7.0 * b) * (1.0 - 0.6 * b);
		p += out_way * b * (0.12 + 0.4 * fract(shard * 7.3));
		p.y -= b * b * 0.18;
		z = (fract(shard * 3.7) - 0.4) * 0.7 * b;
	}
	float r = length(p);
	p = turned(p, -twist * (1.0 - u) * (0.35 + r) - turn * (1.0 - u));
	p *= mix(0.12, 1.0, 1.0 - (1.0 - u) * (1.0 - u)) * (1.0 + 0.025 * sin(pulse * PI));
	VERTEX = vec3(p, cup * dot(p, p) + z);
}

void fragment() {
	float r = length(flat_at);
	float side = (1.0 - abs(UV.x)) * COLOR.r * 0.4;
	float tip = (1.0 - UV.y) * COLOR.g;
	float edge = min(side, tip);
	float soft = fwidth(edge) + 0.001;
	// from the outline inwards: a thin deep violet line, the bright edge, then the body
	float line = 1.0 - smoothstep(edge_width * 0.45, edge_width * 0.45 + soft, edge);
	float bright = 1.0 - smoothstep(edge_width * 1.2, edge_width * 3.0, edge);
	float veins = 0.5 + 0.5 * sin(UV.x * 11.0 + sin(r * 9.0 + shard) * 1.4);
	float cloud = 0.5 + 0.5 * sin(flat_at.x * 13.0 + age * 1.3) * sin(flat_at.y * 11.0 - age);
	vec3 colour = mix(body_colour, shadow_colour, 0.16 * smoothstep(0.5, 1.0, veins) * smoothstep(0.2, 0.55, r) * (1.0 - bright) + 0.25 * cloud * smoothstep(0.55, 1.0, r) + 0.3 * smoothstep(0.55, 0.95, r));
	colour = mix(colour, edge_colour, bright * 0.95);
	colour = mix(colour, shadow_colour, line);
	bright = max(bright, line);
	float heart = 1.0 - smoothstep(0.08, 0.72, r);
	colour = mix(colour, heart_colour, heart * heart * 0.95 + 0.0);
	float young = (1.0 - smoothstep(0.55, 1.0, unwind)) * (1.0 - smoothstep(0.1, 0.5, abs(UV.x)));  // a white streak along each winding petal
	colour = mix(colour, heart_colour, young);
	float alpha = mix(body_alpha, 0.94, max(max(bright, heart), young));
	ALBEDO = colour * brightness * (1.0 + 0.35 * bright * (1.0 - line) + 0.5 * heart + 0.45 * sin(pulse * PI));
	ALPHA = clamp(alpha * (1.0 - smoothstep(0.35, 1.0, broken)) * smoothstep(0.0, 0.12, unwind), 0.0, 1.0);
}
