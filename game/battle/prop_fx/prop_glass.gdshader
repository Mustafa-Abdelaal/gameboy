shader_type spatial;
render_mode unshaded, shadows_disabled;
// A ball of dark glass with a light inside: the glow sits behind the surface (it slides as the eye moves), then
// come the coloured body, the dark edge, a thin lit rim and one glossy window of light. Colours are linear.

#include "res://game/battle/prop_fx/prop_shape.gdshaderinc"

uniform vec3 deep = vec3(0.05, 0.002, 0.008);
uniform vec3 body = vec3(0.45, 0.008, 0.03);
uniform vec3 warm = vec3(1.5, 0.22, 0.03);
uniform vec3 core = vec3(7.0, 4.2, 0.9);
uniform vec3 rim = vec3(0.75, 0.05, 0.035);
uniform vec3 gloss = vec3(3.0, 2.2, 1.9);
uniform vec3 light_from = vec3(-0.5, 0.75, 0.45);
uniform float body_until = 0.42;        // sizes are shares of the ball's outline, from the middle
uniform float warm_until = 0.24;
uniform float core_until = 0.09;
uniform float rim_from = 0.95;
uniform float gloss_from = 0.985;
uniform sampler2D swirl : filter_linear_mipmap, repeat_enable;
uniform float swirl_size = 0.35;
uniform float swirl_flow = 0.25;

void vertex() {
	shape(VERTEX, NORMAL, TANGENT, UV, COLOR);
}

void fragment() {
	if (faded(FRAGCOORD.xy)) {
		discard;
	}
	vec3 n = normalize(NORMAL) * (FRONT_FACING ? 1.0 : -1.0);
	float out_from_middle = sqrt(max(1.0 - pow(max(dot(n, VIEW), 0.0), 2.0), 0.0));
	float wobble = texture(swirl, n.xy * swirl_size + vec2(TIME * swirl_flow, -TIME * swirl_flow * 0.6)).r - 0.5;
	float flame = out_from_middle + wobble * 0.35 - heat * 0.6;
	vec3 tone = mix(body, deep, cut(body_until, flame * 0.7));
	tone = mix(warm, tone, cut(warm_until, flame));
	tone = mix(core, tone, cut(core_until, flame));
	tone = mix(tone, rim, cut(rim_from, out_from_middle));
	ALBEDO = mix(tone, gloss, cut(gloss_from, dot(n, normalize(normalize(light_from) + VIEW))));
}
