shader_type spatial;
render_mode unshaded, fog_disabled;
// The rock of Madara's meteors. Its own light (a cool sky above, dark below), so it looks the same whatever the arena's
// lights do. The pictures are laid on from three sides in the mesh's own space: no seam, and they turn with the rock.
// Two sizes of each, the second turned, hide the repeats.

uniform sampler2D pits : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D pits_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D cracks : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D cracks_normal : hint_normal, filter_linear_mipmap_anisotropic;

uniform vec3 rock_colour : source_color = vec3(0.46, 0.47, 0.46);
uniform vec3 sky_light : source_color = vec3(0.80, 0.87, 0.95);
uniform vec3 under_light : source_color = vec3(0.50, 0.54, 0.58);
uniform vec3 edge_light : source_color = vec3(0.75, 0.80, 0.86);
uniform vec3 key_from = vec3(-0.65, 0.45, 0.55);
uniform float detail_tiles = 2.3;
uniform float bump = 1.1;
uniform float lumps = 0.15;           // how deep the hollows between the lumps go, as a share of the radius
uniform float day = 1.0;             // 0 = in the full shade of the other rock

varying vec3 at;
varying vec3 way;
varying mat3 turn;
varying float hollow;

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

// 0 = on top of a lump, 1 = at the bottom of a hollow
float depth_at(vec3 p) {
	return smoothstep(0.25, 0.8, noise(p * 2.6 + 11.0)) * 0.65 + noise(p * 6.5 + 5.0) * 0.35;
}

void vertex() {
	at = VERTEX;
	hollow = depth_at(at);
	float s = 0.03;
	vec3 slope = vec3(depth_at(at + vec3(s, 0.0, 0.0)), depth_at(at + vec3(0.0, s, 0.0)), depth_at(at + vec3(0.0, 0.0, s))) - hollow;
	slope *= lumps / s;
	way = normalize(NORMAL + slope - NORMAL * dot(slope, NORMAL));
	VERTEX *= 1.0 - lumps * hollow;
	turn = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
}

vec4 tri(sampler2D map, vec3 p, vec3 w) {
	return texture(map, p.zy) * w.x + texture(map, p.xz) * w.y + texture(map, p.xy) * w.z;
}

// the bend of a normal map, laid on from three sides, as an offset in the mesh's space
vec3 tri_bend(sampler2D map, vec3 p, vec3 w) {
	vec2 x = texture(map, p.zy).xy * 2.0 - 1.0;
	vec2 y = texture(map, p.xz).xy * 2.0 - 1.0;
	vec2 z = texture(map, p.xy).xy * 2.0 - 1.0;
	return vec3(0.0, x.y, x.x) * w.x + vec3(y.x, 0.0, y.y) * w.y + vec3(z.x, z.y, 0.0) * w.z;
}

void fragment() {
	vec3 n = normalize(way);
	vec3 w = pow(abs(n), vec3(6.0));
	w /= w.x + w.y + w.z;
	vec3 p = at * detail_tiles;
	// a turned, larger and a smaller copy
	mat3 other = mat3(vec3(0.80, 0.36, -0.48), vec3(-0.60, 0.48, -0.64), vec3(0.0, 0.80, 0.60));
	vec3 q = other * at * detail_tiles * 3.7;
	vec3 big = at * 0.9 + vec3(0.37, 0.11, 0.73);
	float grain = tri(pits, p, w).r;
	float fine = tri(pits, q, w).r;
	float torn = tri(cracks, big, w).r;
	float torn_small = tri(cracks, p * 1.6 + vec3(0.5), w).r;
	float shade = COLOR.r;

	vec3 bend = tri_bend(cracks_normal, big, w) * 0.9 + tri_bend(pits_normal, p, w) * 0.7 + tri_bend(pits_normal, q, w) * 0.35
			+ tri_bend(cracks_normal, p * 1.6 + vec3(0.5), w) * 0.5;
	vec3 local = normalize(n + bend * bump);
	vec3 world = normalize(turn * local);
	vec3 smooth_world = normalize(turn * n);
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 ball = normalize(turn * at);

	vec3 albedo = rock_colour * (0.25 + 1.5 * shade) * (0.45 + 1.1 * grain) * (0.6 + 0.8 * fine) * (0.55 + 1.6 * torn) * (0.7 + 1.0 * torn_small);
	float up = smoothstep(-0.55, 0.9, world.y * 0.6 + ball.y * 0.4);
	float key = max(dot(world, normalize(key_from)), 0.0);
	vec3 light = mix(under_light, sky_light, up) + sky_light * key * key * 1.3;
	vec3 colour = albedo * light * mix(1.25, 0.55, hollow);
	// the speckled rough edge where the light catches it
	float rim = pow(1.0 - clamp(dot(smooth_world, eye), 0.0, 1.0), 2.6);
	float speck = smoothstep(0.38, 0.75, fine) * smoothstep(0.25, 0.65, grain) + smoothstep(0.62, 0.9, shade);
	colour += edge_light * rim * (0.03 + 0.55 * speck) * (0.35 + 0.65 * smoothstep(-0.2, 0.8, dot(smooth_world, normalize(key_from))));
	ALBEDO = colour * mix(0.28, 1.0, day);
}
