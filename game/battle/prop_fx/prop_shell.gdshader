shader_type spatial;
render_mode unshaded, shadows_disabled;
// The lacquered shell of a bomb: two hard tones, a glossy window of light like on a toy, and seams (UV lines)
// that open and glow as `heat` rises, until the whole shell glows in patches. Colours are linear.

#include "res://game/battle/prop_fx/prop_shape.gdshaderinc"

uniform vec3 shade = vec3(0.085, 0.004, 0.012);
uniform vec3 lit = vec3(0.42, 0.012, 0.03);
uniform vec3 bright = vec3(0.75, 0.03, 0.045);
uniform vec3 gloss = vec3(2.6, 1.7, 1.5);
uniform vec3 rim = vec3(1.0, 0.16, 0.06);
uniform vec3 seam_cold = vec3(0.03, 0.002, 0.005);
uniform vec3 seam_warm = vec3(1.0, 0.1, 0.004);
uniform vec3 seam_hot = vec3(5.5, 2.6, 0.35);
uniform vec3 light_from = vec3(-0.5, 0.75, 0.45);
uniform float shade_until = 0.08;
uniform float bright_from = 0.78;
uniform float gloss_from = 0.983;
uniform float rim_from = 0.68;
uniform float seams_round = 8.0;        // seams from pole to pole
uniform vec2 seams_level = vec2(0.3, 0.7);  // rings, from the bottom (0) to the top (1)
uniform float seam_width = 0.018;
uniform float seam_opens = 1.6;         // how much wider at full heat
uniform float glow_reach = 2.6;         // the warm band beside a seam, in seam widths
uniform sampler2D patches : filter_linear_mipmap, repeat_enable;
uniform vec2 patch_repeat = vec2(3.0, 1.5);
uniform float patches_from = 0.55;      // the heat at which the shell itself begins to glow
uniform float patch_flow = 0.06;

void vertex() {
	shape(VERTEX, NORMAL, TANGENT, UV, COLOR);
}

void fragment() {
	if (faded(FRAGCOORD.xy)) {
		discard;
	}
	vec3 n = normalize(NORMAL) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 from = normalize(light_from);
	float toward = dot(n, from);
	vec3 tone = mix(shade, lit, cut(shade_until, toward));
	tone = mix(tone, bright, cut(bright_from, toward));
	tone = mix(tone, rim, cut(rim_from, 1.0 - dot(n, VIEW)) * (1.0 - cut(shade_until, toward)));

	// Distance to the nearest seam, the same width near the poles as at the belt.
	float round_part = max(sin(UV.y * PI), 0.02);
	float to_long = (0.5 - abs(fract(UV.x * seams_round) - 0.5)) / seams_round * 2.0 * round_part;
	float to_level = min(abs(UV.y - seams_level.x), abs(UV.y - seams_level.y));
	float near = min(to_long, to_level);
	float wide = seam_width * (1.0 + seam_opens * heat);

	float noise = texture(patches, UV * patch_repeat + vec2(0.0, TIME * patch_flow)).r;
	float glowing = cut(1.0 - clamp((heat - patches_from) / (1.0 - patches_from), 0.0, 1.0) * 0.45, noise);
	tone = mix(tone, seam_warm, glowing);
	tone = mix(tone, seam_warm, (1.0 - cut(wide * mix(1.0, glow_reach, heat) * 0.5, near)) * step(0.05, heat));
	vec3 seam = mix(seam_cold, seam_warm, clamp(heat * 3.0, 0.0, 1.0));
	seam = mix(seam, seam_hot, clamp(heat * 1.5 - 0.5, 0.0, 1.0));
	tone = mix(tone, seam, 1.0 - cut(wide * 0.5, near));

	tone = mix(tone, gloss, cut(gloss_from, dot(n, normalize(from + VIEW))) * (1.0 - heat * 0.6));
	ALBEDO = mix(tone, seam_hot, clamp(heat * 4.0 - 3.6, 0.0, 1.0));
}
