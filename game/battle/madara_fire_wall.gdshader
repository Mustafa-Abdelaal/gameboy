shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, alpha_to_coverage;
// One sheet of the wall of fire. Opaque with holes, so sheets behind it cost nothing where it covers them.
// UV: x along the sheet (0 to 1), y up it (0 = floor). The sheet is larger than the fire on it: the fire ends in petals.
#include "res://game/battle/madara_fire_common.gdshaderinc"

uniform vec2 reach = vec2(10.0, 6.0);
uniform vec2 sheet = vec2(28.0, 14.0);
uniform float depth = 3.2;
uniform float bow = 0.0;
uniform float lean = 0.0;
// How far the lower half rolls out towards the breather.
uniform float belly = 0.0;
uniform float seed = 0.0;
uniform float cool = 0.0;
uniform float heart = 0.0;
uniform float erode = 0.0;

void vertex() {
	float x = UV.x * 2.0 - 1.0;
	float v = UV.y;
	float surge = 0.75 + 0.25 * sin(UV.x * 17.0 + time_s * 7.0 + seed * 9.0);
	VERTEX = vec3(x * sheet.x * 0.5, v * sheet.y, bow * (1.0 - x * x) + lean * v * v * v - belly * sin(v * 2.7) * surge);
}

void fragment() {
	vec4 c = fire(vec2((UV.x - 0.5) * sheet.x, UV.y * sheet.y), depth, reach, seed, cool, heart, erode);
	// Where a lobe is wider than the sheet it ends in a frayed round edge, not in a straight cut.
	vec2 out_there = pow(abs(vec2(UV.x * 2.0 - 1.0, UV.y)), vec2(4.0));
	float fray = texture(petals, UV * sheet * 0.12 + vec2(seed, -flow * 0.45)).g - 0.5;
	c.a = min(c.a, 0.5 + (0.75 - out_there.x - out_there.y + fray * 0.9) * 4.0);
	ALBEDO = c.rgb;
	// Smooth edges: the slope in `a` becomes coverage of the screen's extra samples, still without any see-through layer.
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.3;
	ALPHA_ANTIALIASING_EDGE = 0.2;
	ALPHA_TEXTURE_COORDINATE = UV;
}
