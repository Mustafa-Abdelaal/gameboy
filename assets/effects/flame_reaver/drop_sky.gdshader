shader_type spatial;
// The depth behind him while he hangs in the sky: teal and violet haze, ribbons of golden light, small lights.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"
#include "res://assets/effects/flame_reaver/drop_noise.gdshaderinc"

uniform vec4 color_teal : source_color = vec4(0.015, 0.23, 0.29, 1.0);
uniform vec4 color_violet : source_color = vec4(0.07, 0.03, 0.2, 1.0);
uniform vec4 color_gold : source_color = vec4(1.0, 0.64, 0.32, 1.0);
uniform float behind = 6.0;

// Turned to the camera, and pushed `behind` metres away from it, so fighters at the same place stand in front.
void vertex() {
	vec3 centre = MODELVIEW_MATRIX[3].xyz;
	VERTEX = centre + vec3(VERTEX.xy * length(MODEL_MATRIX[0].xyz), 0.0);
	VERTEX += normalize(VERTEX) * behind;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

float haze(vec2 q) {
	return drop_noise(q) * 0.5 + drop_noise(q * 2.1 + 5.0) * 0.3 + drop_noise(q * 4.3 + 9.0) * 0.2;
}

float ribbon(vec2 p, float bend, float place, float lean, float seed) {
	float mid = place + lean * p.y + bend * sin(p.y * 3.1 + seed) + 0.03 * sin(p.y * 11.0 + seed * 3.0 + fx_age * 0.8);
	float d = abs(p.x - mid);
	float side = p.x - mid;
	float fibres = pow(drop_noise(vec2(side * 170.0 + seed + sin(p.y * 7.0 + seed) * 2.5, p.y * 2.5 - fx_age * 0.4)), 2.5) * 1.6;
	float grit = step(0.93, gfx_hash(floor(vec2(p.x, p.y) * 420.0))) * 1.6;
	return (exp(-d * 420.0) * 0.8 + exp(-d * 46.0) * (0.10 + fibres * 0.5 + grit * exp(-d * 20.0)) * 0.6) * smoothstep(0.1, 0.5, drop_noise(vec2(p.y * 4.0 + seed, seed)) + 0.15);
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * 2.0;
	float r = length(p);
	float cloud = haze(p * 5.0 + vec2(fx_age * 0.15, 0.0));
	vec2 bent = p + (vec2(haze(p * 9.0), haze(p * 9.0 + 4.0)) - 0.5) * 0.22;
	float rocks = smoothstep(0.50, 0.62, haze(vec2(bent.x * 9.0 + 3.0, bent.y * 3.2 + 6.0)));
	vec3 col = mix(color_teal.rgb, color_violet.rgb, smoothstep(0.35, 0.65, cloud)) * (0.35 + cloud);
	col *= 1.0 - rocks * 0.72;
	float gold = ribbon(p, 0.06, -0.30, 0.35, 1.3) + ribbon(p, 0.05, -0.24, 0.42, 4.1) * 0.7 + ribbon(p, 0.04, 0.17, -0.10, 2.6) + ribbon(p, 0.07, 0.42, -0.5, 7.7) * 0.8;
	col += color_gold.rgb * gold * 0.55;
	vec2 cell = floor(p * 38.0);
	vec2 seat = fract(p * 38.0) - vec2(gfx_hash(cell), gfx_hash(cell + 7.0)) * 0.6 - 0.2;
	float lone = step(0.9, gfx_hash(cell + 3.0));
	float blink = 0.5 + 0.5 * sin(fx_age * 5.0 + gfx_hash(cell + 5.0) * TAU);
	col += mix(color_gold.rgb, vec3(0.6, 0.75, 1.0), gfx_hash(cell + 9.0)) * lone * exp(-dot(seat, seat) * 160.0) * blink * 2.2;
	float a = (1.0 - smoothstep(0.35, 0.95, r)) * fx_fade;
	ALBEDO = col * a;
	ALPHA = a;
}
