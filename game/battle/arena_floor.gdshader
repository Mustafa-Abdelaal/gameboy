shader_type spatial;
// One floor shader for every stage. Pattern and colours are per-stage material values.
// Coordinates are the mesh's own (local), so the floor moves with the stage root.
render_mode blend_mix, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 base_color : source_color = vec3(0.015, 0.017, 0.024);
uniform vec3 base_color_2 : source_color = vec3(0.03, 0.032, 0.045);
uniform float roughness_base : hint_range(0.0, 1.0) = 0.2;
uniform float roughness_var : hint_range(0.0, 1.0) = 0.15;
uniform float metallic_base : hint_range(0.0, 1.0) = 0.0;
uniform float vein_scale = 0.35;
uniform int pattern = 0;            // 0 hex grid, 1 square tiles, 2 glowing cracks, 3 none
uniform float cell_size = 1.6;
uniform float line_width = 0.025;
uniform vec3 line_color : source_color = vec3(0.25, 0.7, 1.0);
uniform float line_energy = 2.5;
uniform float line_fade_start = 6.0;
uniform float line_fade_end = 11.0;
uniform vec3 ring_color : source_color = vec3(1.0, 0.78, 0.4);
uniform float ring_energy = 3.0;
uniform vec4 ring_radii = vec4(3.0, 7.0, 11.2, 0.0);  // 0 = no ring
uniform float ring_width = 0.05;
uniform float emission_scale = 1.0;  // written by the lighting preset (ultimate dims it)

varying vec3 lpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float a = 0.5; float s = 0.0; for (int i = 0; i < 4; i++) { s += a * vnoise(p); p *= 2.03; a *= 0.5; } return s; }

// Distance to the nearest hex edge (cell size = flat-to-flat).
float hex_edge(vec2 p) {
	p /= cell_size;
	const vec2 s = vec2(1.0, 1.7320508);
	vec4 hc = floor(vec4(p, p - vec2(0.5, 1.0)) / s.xyxy) + 0.5;
	vec4 h = vec4(p - hc.xy * s, p - (hc.zw + 0.5) * s);
	vec2 q = dot(h.xy, h.xy) < dot(h.zw, h.zw) ? h.xy : h.zw;
	q = abs(q);
	return (0.5 - max(dot(q, s * 0.5), q.x)) * cell_size;
}
float square_edge(vec2 p) {
	vec2 g = abs(fract(p / cell_size) - 0.5);
	return (0.5 - max(g.x, g.y)) * cell_size;
}
// Voronoi border distance for cracks.
float crack_edge(vec2 p) {
	p /= cell_size;
	vec2 n = floor(p); vec2 f = fract(p);
	vec2 mg; vec2 mr; float md = 8.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = vec2(float(i), float(j));
		vec2 o = vec2(hash(n + g), hash(n + g + 17.0));
		vec2 r = g + o - f; float d = dot(r, r);
		if (d < md) { md = d; mr = r; mg = g; }
	}
	md = 8.0;
	for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) {
		vec2 g = mg + vec2(float(i), float(j));
		vec2 o = vec2(hash(n + g), hash(n + g + 17.0));
		vec2 r = g + o - f;
		if (dot(mr - r, mr - r) > 0.00001) md = min(md, dot(0.5 * (mr + r), normalize(r - mr)));
	}
	return md * cell_size;
}
// Anti-aliased line from a distance: about one pixel of soft edge (fwidth), as result 09 suggests.
float aa_line(float d, float w) { float fw = max(fwidth(d), 1e-4); return 1.0 - smoothstep(w - fw, w + fw, d); }

void vertex() { lpos = VERTEX; }

void fragment() {
	vec2 p = lpos.xz;
	float r = length(p);
	float n = fbm(p * vein_scale);
	ALBEDO = mix(base_color, base_color_2, smoothstep(0.35, 0.75, n));
	ROUGHNESS = clamp(roughness_base + (n - 0.5) * roughness_var, 0.02, 1.0);
	METALLIC = metallic_base;
	float fade = 1.0 - smoothstep(line_fade_start, line_fade_end, r);
	float lines = 0.0;
	if (pattern == 0) lines = aa_line(hex_edge(p), line_width);
	else if (pattern == 1) lines = aa_line(square_edge(p), line_width);
	else if (pattern == 2) lines = aa_line(crack_edge(p), line_width * (0.6 + 0.8 * n));
	vec3 em = line_color * line_energy * lines * fade;
	for (int i = 0; i < 4; i++) {
		if (ring_radii[i] > 0.0) em += ring_color * ring_energy * aa_line(abs(r - ring_radii[i]), ring_width);
	}
	ROUGHNESS = mix(ROUGHNESS, 0.6, lines);  // grooves read as cut lines, not mirror
	EMISSION = em * emission_scale;
}
