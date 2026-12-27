shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, alpha_to_coverage;
// The narrow jet from the mouth to the floor: a yellow core in a ragged orange skin, flaring at its end.
// UV: x around, y from the mouth (0) on.
#include "res://game/battle/madara_fire_common.gdshaderinc"

uniform float len = 1.0;
uniform float root_radius = 0.05;
uniform float end_radius = 0.5;
uniform float erode = 0.0;

varying vec3 outward;

void vertex() {
	float a = UV.x * TAU;
	float wave = 1.0 + sin(UV.y * len * 4.0 - time_s * 45.0 + a * 2.0) * 0.18 * smoothstep(0.0, 0.3, UV.y);
	float flare = mix(root_radius, end_radius, clamp(len / 3.0, 0.0, 1.0));  // just born it is as narrow as his mouth
	float r = mix(root_radius, flare, UV.y * 0.35 + 0.65 * pow(UV.y, 3.0)) * wave;
	VERTEX = vec3(cos(a) * r, sin(a) * r, UV.y * len);
	outward = (MODELVIEW_MATRIX * vec4(cos(a), sin(a), 0.0, 0.0)).xyz;
}

void fragment() {
	float along = UV.y * len;
	float large = texture(petals, vec2(UV.x * 2.0, time_s * 3.2 - along / 2.6)).r;
	float small = texture(petals, vec2(UV.x * 4.0 + 0.3, time_s * 7.0 - along / 0.9)).r;
	float detail = (large - 0.5) * 0.6 + (small - 0.5) * 0.4;
	float middle = abs(dot(normalize(outward), VIEW));  // 0 at its outline, 1 down its middle
	float ends = 1.6 * smoothstep(0.7, 1.0, UV.y + detail * 0.35);  // it frays into the floor
	ALBEDO = heat_colour(0.12 + middle * 0.62 + detail * 0.65 - UV.y * 0.08, 0.0);
	ALPHA = clamp(0.5 + (middle + detail * 0.9 - 0.3 - erode * 1.3 - ends) * 1.5, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.3;
	ALPHA_ANTIALIASING_EDGE = 0.2;
	ALPHA_TEXTURE_COORDINATE = UV;
}
