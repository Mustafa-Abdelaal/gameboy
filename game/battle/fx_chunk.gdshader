shader_type spatial;
// A thick piece of debris (FxDebris): lit in two tones like the painted ground, with an edge that glows and cools.
// The mesh carries in COLOR how far each spot is from the three edges of its triangle (1 = no real edge there).
// Per piece, INSTANCE_CUSTOM: x how hot it still is (0 to 1), y its own shade of the colour.
render_mode specular_disabled, cull_back;

uniform vec3 low;
uniform vec3 mid;
uniform vec3 high;
uniform float edge = 0.2;        // how wide the glowing edge is while it is hottest
uniform float gloss = 0.0;       // wet or waxy: a hard bright spot
uniform float glow_through = 0.0; // how much the whole piece glows at first, not only its edge
uniform vec3 shade_color : source_color = vec3(0.42, 0.38, 0.58);

varying vec3 from_edge;
varying flat float heat;
varying flat float shade;
varying vec3 spot_on_piece;

float dice(vec3 p) {
	p = fract(p * 0.3183 + vec3(0.11, 0.17, 0.13));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

// Soft blotches from 0 to 1: they break the glowing edge up, or a piece looks like a wire box.
float blotches(vec3 p) {
	vec3 i = floor(p);
	vec3 f = smoothstep(0.0, 1.0, fract(p));
	return mix(
		mix(mix(dice(i), dice(i + vec3(1, 0, 0)), f.x), mix(dice(i + vec3(0, 1, 0)), dice(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(dice(i + vec3(0, 0, 1)), dice(i + vec3(1, 0, 1)), f.x), mix(dice(i + vec3(0, 1, 1)), dice(i + vec3(1, 1, 1)), f.x), f.y),
		f.z);
}

void vertex() {
	spot_on_piece = VERTEX;
	from_edge = COLOR.rgb;
	heat = INSTANCE_CUSTOM.x;
	shade = INSTANCE_CUSTOM.y;
}

void fragment() {
	vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	ALBEDO = mix(low, mid, smoothstep(-0.5, 0.35, up.y)) * mix(0.75, 1.25, shade);
	float e = min(from_edge.x, min(from_edge.y, from_edge.z));
	float patchy = blotches(spot_on_piece * 3.4 + shade * 40.0) * 0.65 + blotches(spot_on_piece * 8.0 + shade * 90.0) * 0.35;
	float wide = edge * (0.35 + 0.65 * heat) * smoothstep(0.62 - 0.3 * heat, 0.95 - 0.25 * heat, patchy) * 2.4;
	float rim = wide > 0.01 ? 1.0 - smoothstep(wide * 0.55, wide, e) : 0.0;
	vec3 cooling = mix(high * vec3(0.35, 0.12, 0.1), high, heat * heat * smoothstep(0.0, 0.6, 1.0 - e / max(wide, 0.01)));
	EMISSION = cooling * max(rim * smoothstep(0.0, 0.15, heat), glow_through * heat * heat);
	ROUGHNESS = 1.0;
}

void light() {
	float lit = smoothstep(-0.05, 0.12, dot(NORMAL, LIGHT)) * ATTENUATION;
	DIFFUSE_LIGHT += (LIGHT_IS_DIRECTIONAL ? mix(shade_color * 0.6, vec3(1.0), lit) : vec3(lit)) * LIGHT_COLOR / PI;
	float spot = smoothstep(0.9, 0.93, dot(NORMAL, normalize(LIGHT + VIEW)));
	DIFFUSE_LIGHT += gloss * spot * lit * LIGHT_COLOR;
}
