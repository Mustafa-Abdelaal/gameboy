shader_type spatial;
// The jagged cross of light when the star opens: one long bolt across the picture, a shorter one up and down.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"
#include "res://assets/effects/flame_reaver/drop_noise.gdshaderinc"

uniform vec4 color_hot : source_color = vec4(1.0, 0.95, 1.0, 1.0);
uniform vec4 color_mid : source_color = vec4(0.4, 0.12, 1.0, 1.0);
uniform float intensity = 2.4;
uniform float upright = 0.35;  // length of the upright bolt against the lying one
uniform float jag = 0.03;
uniform float behind = 0.0;

// Turned to the camera, and pushed `behind` metres away from it, so fighters at the same place stand in front.
void vertex() {
	vec3 centre = MODELVIEW_MATRIX[3].xyz;
	VERTEX = centre + vec3(VERTEX.xy * length(MODEL_MATRIX[0].xyz), 0.0);
	VERTEX += normalize(VERTEX) * behind;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

// Light of one bolt along x (x from -1 to 1): a thin white line that jumps about, with a violet glow.
vec2 bolt(float x, float y, float long, float seed) {
	float s = clamp(1.0 - abs(x) / long, 0.0, 1.0);
	float beat = mod(floor(fx_age * 22.0), 8.0) + seed;  // small numbers: with large ones the noise tears
	float way = (drop_noise(vec2(x * 16.0, beat)) - 0.5) * 2.0 + (drop_noise(vec2(x * 47.0, beat + 3.0)) - 0.5) * 0.9;
	float d = abs(y - way * jag * smoothstep(0.0, 0.12, abs(x)));
	float thin = 0.0055 * s + 0.0004;
	return vec2(exp(-d / thin), exp(-d / (thin * 6.0)) * 0.55) * smoothstep(0.0, 0.25, s);
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * 2.0;
	float open = 1.0 - exp(-fx_age * 14.0);
	vec2 light = bolt(p.x, p.y, open, 1.0) + bolt(p.y, p.x, open * upright, 12.0) * 0.8;
	float r = length(p);
	light += vec2(exp(-r * 42.0), exp(-r * 13.0) * 0.5);
	ALBEDO = (color_hot.rgb * light.x + color_mid.rgb * light.y) * intensity * fx_fade * (1.0 - smoothstep(0.9, 1.0, r));
}
