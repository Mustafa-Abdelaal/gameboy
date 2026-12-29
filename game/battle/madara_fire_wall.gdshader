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
// The fire that runs over the ground: half its width, how far its sides trail back (metres), and how far the sheet goes on past them.
// Above 0 the sheet is bent into one round bow with a lumpy skin, so its outline is never a straight line.
uniform vec3 bow_round = vec3(0.0);
uniform float swell = 0.0;
// How much colder the licks inside the running fire are.
uniform float lick_share = 1.3;
// How much deeper the colours get towards the crest.
uniform float dark_top = 0.0;

void vertex() {
	float x = UV.x * 2.0 - 1.0;
	float v = UV.y;
	float surge = 0.75 + 0.25 * sin(UV.x * 17.0 + time_s * 7.0 + seed * 9.0);
	VERTEX = vec3(x * sheet.x * 0.5, v * sheet.y, bow * (1.0 - x * x) + lean * v * v * v - belly * sin(v * 2.7) * surge);
	if (bow_round.x > 0.0) {
		float s = x * bow_round.z;
		float lump = sin(v * sheet.y * 1.7 - time_s * 13.0 + s * 9.0 + seed * 20.0) * 0.6 + sin(v * sheet.y * 3.9 - time_s * 21.0 - s * 17.0) * 0.4;
		vec2 away = normalize(vec2(s * bow_round.y * 2.0, bow_round.x));  // straight out of the bow
		float out_by = lump * swell * 0.35 * smoothstep(0.0, 0.15, v) + belly * sin(v * 2.7) * surge;
		VERTEX = vec3(s * bow_round.x + away.x * out_by, v * sheet.y, -bow_round.y * s * s + away.y * out_by + lean * v * v);
	}
}

void fragment() {
	float cooler = cool + dark_top * smoothstep(0.12, 0.5, UV.y * sheet.y / reach.y);
	if (swell > 0.0) {
		// Close to the camera one lobe fills half the picture: orange licks race up through it, so it is never one flat yellow.
		vec2 lick = texture(petals, UV * sheet * vec2(0.42, 0.26) + vec2(seed * 3.0 + time_s * 0.5, time_s * 3.0)).rg;
		cooler += lick_share * smoothstep(0.42, 0.62, lick.x * 0.6 + lick.y * 0.4);
	}
	vec4 c = fire(vec2((UV.x - 0.5) * sheet.x, UV.y * sheet.y), depth, reach, seed, cooler, heart, erode);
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
