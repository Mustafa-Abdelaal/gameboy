shader_type spatial;
// The floor of the drop, broken open: dark plates with violet light in the gaps between them, and blades of light along
// the ground. Its outline follows whole plates, so it never shows the straight edge of its sheet.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"
#include "res://assets/effects/flame_reaver/drop_noise.gdshaderinc"

uniform vec4 color_plate : source_color = vec4(0.035, 0.03, 0.05, 1.0);
uniform vec4 color_hot : source_color = vec4(0.95, 0.88, 1.0, 1.0);
uniform vec4 color_mid : source_color = vec4(0.42, 0.08, 1.0, 1.0);
uniform float metres = 15.0;  // width of the sheet
uniform float plate = 1.25;   // metres from plate to plate
uniform float reach = 4.6;    // metres the breaking runs
uniform float intensity = 3.4;

vec2 seat(vec2 cell) {
	return vec2(gfx_hash(cell + 1.7), gfx_hash(cell.yx + 8.3)) * 0.8 + 0.1;
}

void fragment() {
	vec2 m = (UV - 0.5) * metres;
	float r = length(m);
	vec2 q = m / plate + 40.0;
	vec2 base = floor(q);
	vec2 inside = fract(q);
	vec2 best_cell = vec2(0.0);
	vec2 best_way = vec2(0.0);
	float best = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 step_to = vec2(float(x), float(y));
			vec2 way = step_to + seat(base + step_to) - inside;
			float d = dot(way, way);
			if (d < best) {
				best = d;
				best_way = way;
				best_cell = step_to;
			}
		}
	}
	float gap = 9.0;
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			vec2 step_to = best_cell + vec2(float(x), float(y));
			vec2 way = step_to + seat(base + step_to) - inside;
			vec2 between = way - best_way;
			if (dot(between, between) > 0.0001) {
				gap = min(gap, dot(0.5 * (best_way + way), normalize(between)));
			}
		}
	}
	vec2 id = base + best_cell;
	float seat_far = length((id + seat(id) - 40.0) * plate);
	float run = reach * (1.0 - exp(-fx_age * 30.0));
	float on = step(seat_far, run + gfx_hash(id + 4.4) * 1.8 - 0.4);
	float wide = mix(0.17, 0.02, clamp(seat_far / (reach + 1.4), 0.0, 1.0));
	float crack = 1.0 - smoothstep(wide * 0.6, wide, gap);
	float halo = exp(-gap * 16.0) * 0.16;
	float heat = exp(-fx_age * 0.8) * clamp(1.25 - r / (reach + 1.5), 0.0, 1.0);
	float shade = 0.45 + gfx_hash(id + 2.2) * 0.9 + (drop_noise(m * 5.0) - 0.5) * 0.5;
	float bevel = smoothstep(wide, wide + 0.03, gap) * (1.0 - smoothstep(wide + 0.03, wide + 0.10, gap));
	vec3 lit = mix(color_mid.rgb, color_hot.rgb, smoothstep(0.55, 1.0, heat * 1.1));
	vec3 col = color_plate.rgb * shade + color_plate.rgb * bevel * 2.0;
	col += color_mid.rgb * halo * heat * intensity;
	col = mix(col, lit * intensity * heat, crack);
	// blades of light on the ground
	float n = 34.0;
	float x = (atan(m.y, m.x) / TAU + 0.5) * n;
	float bid = mod(floor(x), n);
	float a = gfx_hash(vec2(bid, 3.3));
	float b = gfx_hash(vec2(bid, 7.7));
	float long = mix(2.0, 7.2, a) * (1.0 - exp(-fx_age * 34.0));
	float gone = smoothstep(0.12, 0.6, fx_age);
	float thick = mix(0.08, 0.36, b) * clamp(1.0 - r / max(long, 0.01), 0.0, 1.0) * smoothstep(gone * long, gone * long + 0.8, r);
	float blade = smoothstep(0.0, 0.06, thick - abs(fract(x) - 0.5)) * (1.0 - gone);
	float cover = on * fx_fade;
	ALBEDO = col * cover + mix(color_mid.rgb, color_hot.rgb, b) * blade * intensity * 0.8 * fx_fade;
	ALPHA = clamp(cover, 0.0, 1.0);
}
