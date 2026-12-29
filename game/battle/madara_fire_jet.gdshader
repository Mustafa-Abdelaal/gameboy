shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, alpha_to_coverage;
// The stream from the mouth to the floor: a yellow core in a ragged orange skin, wider all the way to its end.
// UV: x around, y from the mouth (0) on.
#include "res://game/battle/madara_fire_common.gdshaderinc"

uniform float len = 1.0;
uniform float root_radius = 0.05;
uniform float end_radius = 0.5;
uniform float erode = 0.0;
// In the dark shot from above (1): how strongly its colours must be pushed, because the battle's look doesn't do it there.
uniform float dark_shot = 0.0;
uniform float dark_colour = 1.5;

varying vec3 outward;

void vertex() {
	float a = UV.x * TAU;
	float wave = 1.0 + sin(UV.y * len * 4.0 - time_s * 45.0 + a * 2.0) * 0.18 * smoothstep(0.0, 0.3, UV.y);
	float flare = mix(root_radius, end_radius, clamp(len / 3.0, 0.0, 1.0));  // just born it is as narrow as his mouth
	float r = mix(root_radius, flare, UV.y * 0.6 + 0.4 * UV.y * UV.y) * wave;
	// Its skin is torn: tongues stand out of it and run along it.
	float tongue = textureLod(petals, vec2(UV.x * 3.0, time_s * 4.0 - UV.y * len / 1.6), 0.0).r;
	r *= mix(1.0, 0.45 + tongue * 1.3, smoothstep(0.02, 0.35, UV.y));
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
	// A pale yellow core with a thin golden skin: against the white floor only the skin shows its outline.
	vec3 c = heat_colour(mix(0.12, 0.2, dark_shot) + middle * 0.62 + detail * mix(0.65, 0.5, dark_shot) - UV.y * 0.05, 0.0);
	ALBEDO = max(mix(vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), c, mix(1.0, dark_colour, dark_shot)), vec3(0.0));
	ALPHA = clamp(0.5 + (middle + detail * 1.5 - 0.3 - erode * 1.3 - ends) * 1.5, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.3;
	ALPHA_ANTIALIASING_EDGE = 0.2;
	ALPHA_TEXTURE_COORDINATE = UV;
}
