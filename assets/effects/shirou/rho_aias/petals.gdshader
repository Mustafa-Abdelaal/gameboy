shader_type spatial;
// The seven petals of Rho Aias (petals.glb, a disc cut into shards, with the drawing flower.png on it). Half open it is white-hot
// curls in a thick magenta cloud; open, the glowing petals. It covers what is behind it (ALPHA) and adds light on top (ALBEDO is
// already multiplied by its own alpha), so it still glows in daylight.
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, shadows_disabled, fog_disabled;

uniform sampler2D flower : hint_default_black, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D paint : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 heart_colour : source_color;
uniform vec3 hot_colour : source_color;      // round the heart
uniform vec3 body_colour : source_color;
uniform vec3 far_colour : source_color;      // at the tips
uniform vec3 pale_colour : source_color;     // light painted clouds, rims, folded tips
uniform vec3 shadow_colour : source_color;   // dark painted clouds
uniform vec3 behind_colour : source_color;   // inside of the petals seen from behind
uniform vec3 gap_colour : source_color;      // between the petals, near the heart
uniform vec3 cloud_colour : source_color;    // the cloud round the half-open flower
uniform float body_alpha;
uniform float gap_alpha;
uniform float heart_size;    // in radii
uniform float brightness;
uniform float heart_brightness;
uniform float outer_glow;    // light just outside the outline
uniform float cup;           // how far the tips bend towards the enemy, in radii
uniform float twist;         // radians a petal is wound at the start of the opening
uniform float turn;          // radians the whole flower turns while it opens
uniform float reach;         // what flower.png's distances run to, in radii (REACH in make_rho_aias.py)
// set by rho_aias.gd
uniform float unwind;
uniform float pulse;
uniform float broken;
uniform float age;

varying vec2 flat_at;
varying float facing;        // above 0: seen from the enemy's side

vec2 turned(vec2 p, float a) {
	return vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
}

void vertex() {
	float u = unwind * unwind * (3.0 - 2.0 * unwind);
	float shard = COLOR.b;
	flat_at = VERTEX.xy;
	vec2 p = VERTEX.xy;
	float z = 0.0;
	if (broken > 0.0) {
		float b = 1.0 - (1.0 - broken) * (1.0 - broken);
		vec2 out_way = normalize(UV2 + vec2(0.0001));
		p = UV2 + turned(p - UV2, (shard - 0.5) * 6.0 * b) * (1.0 - 0.45 * b);
		p += out_way * b * (0.12 + 0.45 * fract(shard * 7.3));
		p.y -= b * b * 0.18;
		z = (fract(shard * 3.7) - 0.4) * 0.8 * b;
	}
	float r = length(p);
	p = turned(p, twist * (1.0 - u) * (0.1 + r) - turn * (1.0 - u));
	p *= mix(0.12, 1.0, 1.0 - (1.0 - u) * (1.0 - u)) * (1.0 + 0.025 * sin(pulse * PI));
	VERTEX = vec3(p, cup * dot(p, p) + z);
	vec4 middle = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	facing = dot(normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz), -normalize(middle.xyz));
}

void fragment() {
	float r = length(flat_at);
	vec4 drawn = texture(flower, UV);
	float d = (drawn.r - 0.5) * 2.0 * reach;
	float curl = (drawn.b - 0.5) * 2.0 * reach;
	float soft = max(fwidth(r), 0.0015);
	float drift = texture(paint, flat_at * 0.45 + vec2(age * 0.03, -age * 0.045)).r;
	float grain = texture(paint, flat_at * 0.9 - vec2(age * 0.05, 0.0)).b;
	float clouds = clamp(drawn.g + (drift - 0.5) * 0.45, 0.0, 1.0);
	float back = smoothstep(0.1, -0.25, facing);
	float inside = smoothstep(0.0, 0.17, d);

	// the open flower
	float k = r + (clouds - 0.5) * -0.22;
	vec3 colour = mix(hot_colour, body_colour, smoothstep(0.2, 0.55, k));
	colour = mix(colour, far_colour, smoothstep(0.55, 1.05, k) * 0.85);
	colour = mix(colour, behind_colour, back * inside * smoothstep(0.25, 0.6, r) * 0.8);
	colour = mix(colour, shadow_colour, smoothstep(0.5, 0.1, clouds) * smoothstep(0.2, 0.5, r) * 0.55);
	colour = mix(colour, pale_colour, smoothstep(0.55, 1.0, clouds) * mix(0.28, 0.4, back));
	colour = mix(colour, pale_colour, drawn.a * smoothstep(0.02, 0.05, d) * mix(0.07, 0.42, back));
	colour = mix(colour, pale_colour, exp(-max(d, 0.0) / mix(0.014, 0.034, back)) * mix(0.4, 0.85, back));
	float petal = smoothstep(-soft, soft, d);
	float near = exp(-pow(r / 0.5, 2.0));
	float gap = (1.0 - petal) * gap_alpha * near;
	float alpha = petal * body_alpha + gap;
	vec3 lit = (colour * petal * body_alpha + gap_colour * gap) * brightness;
	lit += body_colour * outer_glow * (1.0 - petal) * exp(d / 0.045) * smoothstep(0.35, 0.8, r) * smoothstep(-reach, -0.4 * reach, d)
			* (1.0 - smoothstep(1.02, 1.1, r)) * brightness;  // gone before the disc ends

	// half open: curls in a cloud that has a lump for every petal
	float young = 1.0 - smoothstep(0.45, 0.8, unwind);
	if (young > 0.0) {
		float a = atan(flat_at.y, flat_at.x) + 0.5 * PI;
		float lump = 0.94 + 0.06 * cos(a * 7.0) + (drift - 0.5) * 0.14;
		float cloud = 1.0 - smoothstep(0.88, 1.03, r / lump);
		float hot = smoothstep(-soft, soft, curl + (grain - 0.5) * 0.012);
		vec3 c = mix(cloud_colour, far_colour, smoothstep(0.4, 0.95, drift) * 0.12);
		c = mix(c, body_colour, clamp(exp(min(curl, 0.0) / 0.05) + near, 0.0, 1.0));
		c = mix(c, mix(heart_colour, vec3(1.0), 0.75) * 2.5, hot);
		float ca = max(cloud * 0.97, hot);
		alpha = mix(alpha, ca, young);
		lit = mix(lit, c * ca * brightness, young);
	}

	// the heart eats into the petals
	float heart = exp(-pow(r / (heart_size * (0.85 + 0.3 * clouds)), 2.0));
	lit = mix(lit, heart_colour * heart_brightness * brightness, heart * 0.92);
	lit += hot_colour * exp(-r / heart_size) * 0.5 * petal * brightness;
	alpha = mix(alpha, 1.0, heart);

	// breaking: bright borders on the shards
	float border = (1.0 - smoothstep(0.0, 0.14, COLOR.r)) * smoothstep(0.0, 0.12, broken) * max(petal, 0.0);
	lit = mix(lit, pale_colour * 1.6 * alpha * brightness, border * 0.8);
	float there = (1.0 - smoothstep(0.35, 1.0, broken)) * smoothstep(0.0, 0.1, unwind);
	ALBEDO = lit * (1.0 + 0.5 * sin(pulse * PI)) * there;
	ALPHA = clamp(alpha, 0.0, 1.0) * there;
	PREMUL_ALPHA_FACTOR = 1.0;
}
