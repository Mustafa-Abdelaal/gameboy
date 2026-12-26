shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// The thin bright jet from the mouth, flaring into the wall. UV: x around, y from the mouth (0) to the end (1).
#include "res://game/battle/madara_fire_common.gdshaderinc"

uniform float len = 1.0;
uniform float root_radius = 0.07;
uniform float end_radius = 1.4;
uniform float erode = 0.0;

void vertex() {
	float a = UV.x * TAU;
	float wave = sin(UV.y * len * 5.0 - time_s * 45.0 + a * 2.0) * 0.18 + 1.0;
	float r = mix(root_radius, end_radius, pow(UV.y, 2.6)) * wave;
	VERTEX = vec3(cos(a) * r, sin(a) * r, UV.y * len);
}

void fragment() {
	vec2 q = vec2(UV.x * 2.0, UV.y * len / 3.5 - time_s * 5.0);
	float streak = texture(licks, q).r;
	float small = texture(licks, q * vec2(2.0, 1.0)).g;
	float root = 1.0 - smoothstep(0.25, 0.75, UV.y);
	if (streak + small * 0.6 + root * 1.2 - erode * 1.8 < 0.3 + UV.y * 0.35) {
		discard;
	}
	ALBEDO = fire_colour(streak * 0.8 + small * 0.3 + root * 1.0 + 0.25);
}
