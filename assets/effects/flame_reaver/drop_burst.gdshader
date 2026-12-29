shader_type spatial;
// The blow of the drop: hard spikes of white, violet and black that shoot out of the landing place BEHIND the fighters.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"
#include "res://assets/effects/flame_reaver/drop_noise.gdshaderinc"

uniform vec4 color_hot : source_color = vec4(0.95, 0.88, 1.0, 1.0);
uniform vec4 color_mid : source_color = vec4(0.5, 0.1, 1.0, 1.0);
uniform vec4 color_dark : source_color = vec4(0.012, 0.004, 0.03, 1.0);
uniform float intensity = 1.6;
uniform float behind = 1.8;

// Turned to the camera, and pushed `behind` metres away from it, so fighters at the same place stand in front.
void vertex() {
	vec3 centre = MODELVIEW_MATRIX[3].xyz;
	VERTEX = centre + vec3(VERTEX.xy * length(MODEL_MATRIX[0].xyz), 0.0);
	VERTEX += normalize(VERTEX) * behind;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x) / TAU + 0.5;
	float grow = 1.0 - exp(-fx_age * 42.0);
	float empty = smoothstep(0.10, 0.5, fx_age);
	// violet light around the blow, white only low at the floor, so a pale hero stands out against it
	float going = 1.0 - smoothstep(0.08, 0.4, fx_age);
	float rush = drop_ring_noise(vec2(ang * 90.0, r * 1.6 - fx_age * 5.0), 90.0) * 0.6 + drop_ring_noise(vec2(ang * 230.0, r * 2.5 - fx_age * 9.0), 230.0) * 0.4;
	float ragged = mix(0.4, 1.05, drop_ring_noise(vec2(ang * 26.0, 2.5), 26.0)) * mix(0.8, 1.15, rush);
	float core = pow(clamp(1.0 - length(p * vec2(0.75, 1.0)) / ragged, 0.0, 1.0), 1.1) * going;
	float low = exp(-dot((p + vec2(0.0, 0.05)) * vec2(3.2, 12.0), (p + vec2(0.0, 0.05)) * vec2(3.2, 12.0))) * going;
	vec3 col = mix(color_dark.rgb, mix(color_mid.rgb, color_hot.rgb, smoothstep(0.62, 0.85, rush) * 0.6), smoothstep(0.28, 0.72, rush)) * intensity * core + color_hot.rgb * intensity * low;
	float cover = clamp(core + low, 0.0, 1.0);
	for (int i = 0; i < 4; i++) {
		float n = 13.0 + float(i) * 11.0;
		float x = ang * n + float(i) * 0.37;
		float id = mod(floor(x), n);
		float a = gfx_hash(vec2(id + 3.1, float(i) + 1.7));
		float b = gfx_hash(vec2(id + 11.3, float(i) + 5.9));
		float c = gfx_hash(vec2(id + 27.7, float(i) + 9.1));
		float flat_way = abs(cos(ang * TAU));  // the longest ones lie along the ground
		float reach = mix(0.2, 1.0, pow(a, 2.4)) * mix(0.72, 1.0, flat_way) * grow;
		float from = empty * reach * 0.95;
		float wide = mix(0.05, 0.40, b * b) * clamp(1.0 - r / max(reach, 0.01), 0.0, 1.0) * smoothstep(from, from + 0.12, r + 0.02);
		float off = abs(fract(x) - 0.5 - (b - 0.5) * 0.3);
		float on = smoothstep(0.0, 0.03 + r * 0.10, wide - off);  // softer the further out
		vec3 tint = c < 0.36 ? color_dark.rgb : (c < 0.80 ? color_mid.rgb * intensity : mix(color_mid.rgb, color_hot.rgb, smoothstep(0.0, 0.05, wide - off)) * intensity);
		col = mix(col, tint, on);
		cover = mix(cover, 1.0, on);
	}
	float fade = fx_fade * (1.0 - smoothstep(0.9, 1.0, r));
	ALBEDO = col * fade;
	ALPHA = clamp(cover * fade, 0.0, 1.0);
}
