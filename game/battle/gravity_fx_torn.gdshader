shader_type spatial;
// Torn cloud: dark smoke with ragged holes and glowing edges, eaten away over its life.
// kind 0: a puff facing the camera (QUAD). 1: a disc lying flat that turns like a whirlpool (FLAT). 2: a band round a
// TUBE that runs round it.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform int kind = 0;
uniform vec3 color_dark : source_color = vec3(0.05, 0.005, 0.01);
uniform vec3 color_body : source_color = vec3(0.35, 0.02, 0.04);
uniform vec3 color_hot : source_color = vec3(1.0, 0.35, 0.2);
uniform float hot_energy = 2.0;
uniform float hot_edge = 0.12;   // how wide the glowing edge is
uniform float torn_start = 0.35; // how much is torn away at the start and at the end (0 to 1)
uniform float torn_end = 0.75;
uniform vec2 grain = vec2(3.0, 3.0); // pieces across (round it, for a band) and up
uniform float speed = 0.2;       // turns or pictures per second
uniform float twist = 2.0;       // flat discs: how much the arms are wound
uniform float hole = 0.0;        // flat discs: the empty middle
uniform float seed = 0.0;
uniform float opacity = 1.0;
uniform float soft = 0.07;       // how soft the torn edges are
uniform float floor_cut = -100.0; // puffs: world height below which they fade (the floor)
// Puffs: whole numbers pick the noise, so neighbouring cells agree at their border. gfx_hash is so touchy that rounding
// gives the two sides different values there, and the smoke shows straight square cuts.
uniform bool seamless = false;

varying float high_up;

float torn(vec2 p, float period) {
	float a = gfx_ring_noise(p, period);
	float b = gfx_ring_noise(p * 2.0 + 5.0, period * 2.0);
	float c = gfx_ring_noise(p * 4.0 + 11.0, period * 4.0);
	float d = gfx_ring_noise(p * 8.0 + 3.0, period * 8.0);
	return a * 0.45 + b * 0.28 + c * 0.17 + d * 0.1;
}

float whole_hash(ivec2 cell) {
	uint h = uint(cell.x) * 374761393u + uint(cell.y) * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}

float puff_noise(vec2 p) {
	if (!seamless) {
		return gfx_noise(p);
	}
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(whole_hash(i), whole_hash(i + ivec2(1, 0)), f.x),
			mix(whole_hash(i + ivec2(0, 1)), whole_hash(i + ivec2(1, 1)), f.x), f.y);
}

void vertex() {
	high_up = 1000.0;
	if (kind == 0) {
		float size = length(MODEL_MATRIX[0].xyz);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * size, 0.0), vec4(INV_VIEW_MATRIX[1].xyz * size, 0.0), vec4(INV_VIEW_MATRIX[2].xyz * size, 0.0), MODEL_MATRIX[3]);
		high_up = (MODEL_MATRIX[3].xyz + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size).y;
	}
}

void fragment() {
	float mask;
	float n;
	if (kind == 2) {
		float around = floor(grain.x);
		float high = clamp(UV.y * 2.0, 0.0, 1.0);
		vec2 p = vec2(UV.x * around - fx_age * speed * around, high * grain.y + seed);
		p.y += (gfx_ring_noise(vec2(UV.x * around * 2.0 - fx_age * speed * around, seed), around * 2.0) - 0.5) * 1.2;
		n = torn(vec2(mod(p.x, around), p.y), around);
		mask = smoothstep(0.0, 0.4, high) * smoothstep(1.0, 0.6, high);
	} else {
		vec2 q = (UV - 0.5) * 2.0;
		float r = length(q);
		float around = floor(grain.x);
		float ang = atan(q.y, q.x) / TAU + 0.5;
		if (kind == 1) {
			float wound = ang + twist * log(r + 0.15) * 0.3 - fx_age * speed;
			n = torn(vec2(mod(wound, 1.0) * around, r * grain.y + seed), around);
			mask = smoothstep(hole, hole + 0.25, r) * smoothstep(1.0, 0.55, r);
		} else {
			vec2 p = q * grain * 0.5 + seed + vec2(0.0, -fx_age * speed);
			vec2 bend = vec2(puff_noise(p + 4.0), puff_noise(p + 14.0));
			n = puff_noise(p + bend * 1.6) * 0.5 + puff_noise(p * 2.3 + bend * 2.0) * 0.3 + puff_noise(p * 5.1) * 0.2;
			mask = smoothstep(1.0, 0.3, r);
		}
	}
	float thick = n * 0.9 + mask * 0.55 - 0.45;
	float limit = mix(torn_start, torn_end, fx_progress) * 0.62;
	float body = smoothstep(limit, limit + soft, thick);
	float edge = 1.0 - smoothstep(limit, limit + hot_edge, thick);
	vec3 col = mix(color_body, color_dark, smoothstep(limit, limit + 0.3, thick));
	col = mix(col, color_hot * hot_energy, edge * edge);
	ALBEDO = col;
	ALPHA = clamp(body * mask * 1.6, 0.0, 1.0) * opacity * fx_fade * smoothstep(floor_cut, floor_cut + 0.7, high_up);
}
