shader_type spatial;
// The blue flesh, painted as in the anime: two flat tones of violet blue with a hard edge between them (the hood, the tops
// of the shoulders and every underside are the dark one), and faint upright streaks as in water. It mixes itself with the picture behind it, so arms never show their own insides.
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled, ambient_light_disabled;
#include "susanoo_common.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec3 mid_color = vec3(0.092, 0.050, 1.05);
uniform vec3 deep_color = vec3(0.046, 0.019, 0.27);
uniform vec3 light_color = vec3(0.16, 0.10, 1.7);
uniform vec3 edge_color = vec3(0.10, 0.90, 4.5);
uniform float solid : hint_range(0.0, 1.0) = 0.93;
// the streaks: how many in a metre sideways and upright, how fast they climb, how much they change the tone
uniform vec2 streaks = vec2(1.15, 0.30);
uniform float drift = 0.22;
uniform float mottle = 0.34;
uniform float rim = 0.45;
// heights on the giant's own body, metres: where the dark hood ends over the brow, and where the shoulders begin
uniform float brow = 8.52;
uniform float shoulders = 5.2;

varying vec3 rest;
varying float birth;
varying float height;

void vertex() {
	rest = vec3(UV.x, UV.y, UV2.x);
	birth = UV2.y;
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float left = left_over(birth, height, rest, going());
	if (left < 0.0) {
		discard;
	}
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	vec3 p = rest * vec3(streaks.x, streaks.y, streaks.x) - vec3(0.0, TIME * drift * streaks.y, 0.0);
	float lumps = cloud(p * 0.62 + 3.0) - 0.5;
	// how far a point is inside the dark tone, above 0: dark
	float dark = lumps * 2.4 - 0.62;
	dark = max(dark, -up - 0.30 + lumps * 1.1);
	float neck = 1.0 - smoothstep(1.4, 1.9, abs(rest.x));
	float edge = brow + 0.30 * cos(rest.x * 2.4) + lumps * 0.9 - (rest.z < 0.0 ? 1.6 : 0.0);
	dark = max(dark, mix(-1.0, (rest.y - edge) * 1.4, neck));
	dark = max(dark, (up - 0.62 + lumps * 0.8) * smoothstep(shoulders - 0.6, shoulders, rest.y) * step(abs(rest.x), 3.6) * step(rest.y, 7.6));
	float soft = max(fwidth(dark), 0.0001) * 1.2;
	vec3 color = mix(mid_color, deep_color, smoothstep(-soft, soft, dark));
	color *= 1.0 + mottle * (cloud(p * vec3(2.6, 1.7, 2.6) + 11.0) - 0.5) * 2.0;
	float turn = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	color = mix(color, light_color, rim * smoothstep(0.62, 1.0, turn));
	vec3 behind = textureLod(screen, SCREEN_UV, 0.0).rgb;
	float burn = 1.0 - smoothstep(0.0, 0.05, left);
	ALBEDO = mix(mix(behind, color, solid * above_ground(height)), edge_color, burn);
	ALPHA = 1.0;
}
