shader_type spatial;
// A dark crystal world around the arena (Mydei's ultimate), seen from inside a big ball: slow mist,
// two rows of far shards standing in it with lit sides and glowing tips, and a ring of arches behind.
render_mode unshaded, blend_mix, depth_draw_never, cull_front, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform vec4 color_top : source_color = vec4(0.03, 0.008, 0.05, 1.0);
uniform vec4 color_mist : source_color = vec4(0.27, 0.1, 0.4, 1.0);
uniform vec4 color_low : source_color = vec4(0.38, 0.03, 0.12, 1.0);
uniform vec4 color_shard : source_color = vec4(0.12, 0.005, 0.03, 1.0);
uniform vec4 color_tip : source_color = vec4(1.0, 0.36, 0.42, 1.0);
uniform float mist_speed = 0.05;
uniform float shard_height = 0.42;
uniform float tip_intensity = 0.28;
// Pale arches far off in the mist: how many round the ball, how high they reach, how clear they are.
uniform float arch_count = 15.0;
uniform float arch_height = 0.4;
uniform float arch_strength = 0.0;
// Crystal arches (off = the plain pale ones): the wall between the openings is cut into dark facets with a
// broken top, a glowing line runs round every opening and red light stands in it near the ground.
uniform bool arch_crystal = false;
uniform vec4 color_arch_rim : source_color = vec4(1.0, 0.3, 0.36, 1.0);
uniform float arch_rim_width = 0.012;
uniform float arch_rim_intensity = 1.0;
// Facets across one arch, how many times taller than wide they are, and how bright the lit ones get.
uniform float arch_facets = 6.0;
uniform float arch_facet_tall = 1.8;
uniform float arch_facet_light = 3.0;
// Share of the facets that catch the light, and how high the broken top rises over the arches.
uniform float arch_bright_share = 0.07;
uniform float arch_spike = 0.22;
uniform float arch_glow = 0.5;

varying vec3 local_dir;

void vertex() {
	local_dir = VERTEX;
}

// One row of far shards: rgb its colour, a where it is.
vec4 row(float ang, float h, float count, float tall, float seed) {
	float x = ang * count;
	float cell = floor(x);
	vec4 best = vec4(0.0);
	for (float k = -1.0; k <= 1.0; k += 1.0) {
		float id = mod(cell + k, count);
		float r1 = gfx_hash(vec2(id, seed));
		float r2 = gfx_hash(vec2(id, seed + 3.0));
		float high = tall * mix(0.25, 1.0, r1 * r1);
		float up = clamp((h + 0.08) / (high + 0.08), 0.0, 1.0);
		float middle = cell + k + 0.5 + (r2 - 0.5) * 0.8 * up;
		float half_width = mix(0.22, 0.55, r2) * (1.0 - up);
		float across = (x - middle) / max(half_width, 0.0001);
		float inside = step(abs(across), 1.0) * step(h, high);
		float side = step(across, (r1 - 0.5) * 0.7);
		vec3 col = color_shard.rgb * mix(0.7, 2.0, side) + color_tip.rgb * up * up * up * tip_intensity;
		best = mix(best, vec4(col, 1.0), inside);
	}
	return best;
}

// How far outside the opening of an arch a point is (below 0 = inside it).
float arch_out_by(float ang, float h) {
	float x = (fract(ang * arch_count) - 0.5) / arch_count * TAU;
	float half_width = 0.33 / arch_count * TAU;
	float spring = arch_height - half_width;
	return h < spring ? abs(x) - half_width : length(vec2(x, h - spring)) - half_width;
}

// 1 in the opening of an arch, 0 on the pillars and the wall above.
float arch_opening(float ang, float h) {
	return 1.0 - smoothstep(-0.018, 0.02, arch_out_by(ang, h));
}

// The crystal wall the arches are cut through: rgb its colour, a where it stands.
vec4 crystal_wall(float ang, float h, vec3 air, float mist) {
	float out_by = arch_out_by(ang, h);
	float open = 1.0 - smoothstep(-0.004, 0.004, out_by);
	// The top is a row of spikes of uneven height.
	float teeth = arch_count * 4.0;
	float sx = ang * teeth;
	float tooth = 1.0 - abs(fract(sx) - 0.5) * 2.0;
	float top = arch_height + 0.03 + arch_spike * tooth * (0.25 + 0.75 * gfx_hash(vec2(mod(floor(sx), teeth), 41.0)));
	float standing = (1.0 - open) * (1.0 - smoothstep(top - 0.004, top + 0.004, h)) * step(-0.05, h);
	// A slanted grid cut into triangles: every triangle is one facet with its own shade.
	float across = arch_count * arch_facets;
	vec2 g = vec2(ang * across, h * across / (TAU * arch_facet_tall));
	g.x += g.y * 0.5;
	vec2 cell = floor(g);
	vec2 f = fract(g);
	float upper = step(1.0, f.x + f.y);
	float lot = gfx_hash(vec2(mod(cell.x, across) + upper * 0.37, cell.y * 3.0 + upper * 17.0));
	float to_edge = mix(min(min(f.x, f.y), (1.0 - f.x - f.y) * 0.7), min(min(1.0 - f.x, 1.0 - f.y), (f.x + f.y - 1.0) * 0.7), upper);
	float line = 1.0 - smoothstep(0.0, 0.06, to_edge);
	float up = clamp(h / max(top, 0.001), 0.0, 1.0);
	vec3 col = color_shard.rgb * mix(0.2, arch_facet_light, lot * lot * lot);
	col += color_tip.rgb * step(1.0 - arch_bright_share, lot) * 0.3 * (0.4 + 0.6 * up);
	col += color_arch_rim.rgb * line * 0.1 * (0.3 + up);
	col += color_tip.rgb * pow(up, 5.0) * tip_intensity * 2.0;
	// The glowing cut round the opening, and the red light of the ground on the wall's foot.
	col += color_arch_rim.rgb * exp(-max(out_by, 0.0) / max(arch_rim_width, 0.0001)) * arch_rim_intensity;
	col += color_low.rgb * (1.0 - smoothstep(0.0, 0.2, h)) * arch_glow * (0.4 + mist);
	return vec4(mix(col, air, 0.12), standing);
}

void fragment() {
	vec3 d = normalize(local_dir);
	float h = d.y;
	float ang = atan(d.z, d.x) / TAU + 0.5;
	float drift = fx_age * mist_speed;
	float mist = gfx_ring_noise(vec2(ang * 10.0 + drift, h * 6.0 - drift * 2.0), 10.0) * 0.55
			+ gfx_ring_noise(vec2(ang * 24.0 - drift * 2.0, h * 15.0), 24.0) * 0.3
			+ gfx_ring_noise(vec2(ang * 60.0, h * 36.0 + drift * 3.0), 60.0) * 0.15;
	mist = smoothstep(0.22, 0.78, mist);
	vec3 air = mix(color_mist.rgb, color_top.rgb, smoothstep(0.1, 0.95, h + (mist - 0.5) * 0.6));
	air *= 0.25 + 1.9 * mist * mist;
	vec3 col = air;
	float open = arch_opening(ang, h);
	float wall = 1.0 - smoothstep(arch_height + 0.05, arch_height + 0.3, h);
	if (arch_crystal) {
		// Red light stands in the openings near the ground; the wall is drawn over it.
		col += color_low.rgb * open * (1.0 - smoothstep(0.0, arch_height, h)) * arch_glow * (0.3 + mist) * arch_strength;
		vec4 crystal = crystal_wall(ang, h, air, mist);
		col = mix(col, crystal.rgb, crystal.a * arch_strength);
	} else {
		col = mix(col, air * mix(0.3, 1.0, open) + color_mist.rgb * open * (0.12 + 0.5 * mist * mist), arch_strength * wall);
	}
	vec4 far = row(ang, h, 46.0, shard_height, 3.0);
	col = mix(col, far.rgb * 0.5 + air * 0.6, far.a * 0.55);
	vec4 near = row(ang + 0.006, h, 27.0, shard_height * 0.75, 17.0);
	col = mix(col, near.rgb * 0.8 + air * 0.35, near.a * 0.75);
	col = mix(col, color_low.rgb * (0.35 + mist), (1.0 - smoothstep(-0.02, 0.16, h)) * 0.75);
	ALBEDO = col;
	ALPHA = clamp(fx_fade, 0.0, 1.0);
}
