shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, blend_mix, depth_draw_never, depth_test_disabled;
// The fire at his lips, seen from close by: a small ragged flame that bursts until it fills the picture. One card that
// faces the camera, a little before the mouth. UV: 0 to 1 over a card of `card` metres, the mouth in its middle.
#include "res://game/battle/madara_fire_common.gdshaderinc"

uniform float card = 4.0;
uniform float before_mouth = 0.1;  // metres towards the camera
uniform float radius = 0.05;
// 0 = the small flame that licks upward, 1 = the burst that goes every way.
uniform float burst = 0.0;
// How far its light washes over his face, in metres, and how strongly.
uniform float glow = 0.1;
uniform float glow_strength = 0.6;
uniform vec3 colour_face : source_color;

const float ROUND = TAU / 2.0;  // two pictures around the mouth, so they close: a few huge lobes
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
	vec2 stretch = mix(vec2(1.25, m.y > 0.0 ? 0.6 : 2.4), vec2(0.8, 1.0), burst);
	float r = max(length(m * stretch), 0.0005);
	vec2 polar = vec2(atan(m.x, m.y), log(r));
	float run = flow;
	vec2 s = texture(petals, vec2(polar.x / ROUND + 0.13, (run - polar.y) / ROUND)).rg - 0.5;
	vec2 small = texture(petals, vec2(polar.x / ROUND_SMALL, (run * 1.3 - polar.y) / ROUND_SMALL)).rg - 0.5;
	// Where the pictures get tiny, in the middle of the burst, it is only pale.
	float calm = mix(1.0, smoothstep(0.05, 0.4, r / radius), burst);
	s *= calm;
	small *= calm;
	// Small, it is a few ragged licks that climb; the burst is a few huge round lobes that fly outward.
	float lick = texture(petals, vec2(m.x / (radius * 6.0) + 0.2, run * 0.9 - m.y / (radius * 7.0))).r - 0.5;
	float detail = mix(lick * 0.9 + small.x * 0.55, s.x * 0.75 + small.x * 0.25, burst);
	float deep = 1.0 - r / radius;  // 1 at the mouth, 0 at the outline
	float inside = deep + detail * mix(1.0, 1.2, burst);
	float line = max(fwidth(inside), 0.001);
	float flame = clamp(0.5 + inside / line, 0.0, 1.0);
	float lobe = smoothstep(-0.05, 0.05, s.x + small.x * 0.25 * (1.0 - abs(s.x) * 2.0));
	float loud = mix(0.46 + small.y * 0.1, 0.68 + s.y * 0.6 + small.y * 0.3, lobe) + 0.12 * clamp(deep, 0.0, 1.0) + 0.2 * (1.0 - calm);
	float heat = mix(0.47 + clamp(deep, -0.2, 1.0) * 0.5 + detail * 0.5 + small.y * 0.3, loud, burst);
	float halo = exp(-dot(m, m) / (glow * glow)) * glow_strength;
	ALBEDO = mix(colour_face, heat_colour(heat, 0.0), flame);
	ALPHA = max(flame, halo);
}
