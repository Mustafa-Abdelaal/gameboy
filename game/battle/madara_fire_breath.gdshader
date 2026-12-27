shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, blend_mix, depth_draw_never;
// The fire at his lips, seen from close by: a small ragged flame that bursts until it fills the picture. One card that
// faces the camera, a little before the mouth. UV: 0 to 1 over a card of `card` metres, the mouth in its middle.
#include "res://game/battle/madara_fire_common.gdshaderinc"

uniform float card = 4.0;
uniform float before_mouth = 0.1;  // metres towards the camera
uniform float radius = 0.05;
// 0 = the small flame that licks upward, 1 = the burst that goes every way.
uniform float burst = 0.0;

const float ROUND = TAU / 3.0;  // three pictures around the mouth, so they close
const float ROUND_SMALL = TAU / 8.0;

void vertex() {
	vec3 mouth = MODEL_MATRIX[3].xyz;
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - mouth);
	vec3 at = mouth + to_eye * before_mouth + (INV_VIEW_MATRIX[0].xyz * (UV.x - 0.5) + INV_VIEW_MATRIX[1].xyz * (0.5 - UV.y)) * card;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	vec2 m = vec2(UV.x - 0.5, 0.5 - UV.y) * card;
	// Small, it is a flame: narrow, with its points up. As it bursts it becomes round.
	vec2 stretch = mix(vec2(1.25, m.y > 0.0 ? 0.62 : 1.5), vec2(0.8, 1.0), burst);
	float r = max(length(m * stretch), 0.0005);
	vec2 polar = vec2(atan(m.x, m.y), log(r));
	float run = flow;
	float large = texture(petals, vec2(polar.x / ROUND + 0.13, (run - polar.y) / ROUND)).r;
	vec4 s = texture(petals, vec2(polar.x / ROUND_SMALL, (run * 1.3 - polar.y) / ROUND_SMALL));
	float fine = fine_fire(polar, run * 1.7);
	float detail = (large - 0.5) * 0.5 + (s.r - 0.5) * 0.32 + (fine - 0.5) * 0.18;
	float deep = 1.0 - r / radius;  // 1 at the mouth, 0 at the outline
	float inside = deep + detail * 1.3;
	float line = max(fwidth(inside), 0.001);
	float flame = clamp(0.5 + inside / line, 0.0, 1.0);
	float halo = exp(-pow(r / (radius * 2.0), 2.0)) * 0.7;
	float heat = 0.44 + clamp(deep, -0.4, 1.0) * mix(0.45, 0.2, burst) + detail * 0.7 + (s.g - 0.5) * 0.25;
	ALBEDO = mix(mix(colour_orange, colour_gold, 0.35), heat_colour(heat, 0.0), flame);
	ALPHA = max(flame, halo);
}
