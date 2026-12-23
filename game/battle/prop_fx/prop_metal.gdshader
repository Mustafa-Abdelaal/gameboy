shader_type spatial;
render_mode unshaded, shadows_disabled;
// Toon metal for the things of prop cues: a dark, a middle and a bright tone with hard borders, a small white
// glint and a warm rim. `light_from` is seen from the camera: x right, y up, z to the camera. Colours are linear.

#include "res://game/battle/prop_fx/prop_shape.gdshaderinc"

uniform vec3 shade = vec3(0.075, 0.018, 0.006);
uniform vec3 lit = vec3(0.42, 0.15, 0.02);
uniform vec3 bright = vec3(0.95, 0.48, 0.1);
uniform vec3 glint = vec3(3.0, 2.5, 1.5);
uniform vec3 rim = vec3(0.55, 0.16, 0.025);
uniform vec3 hot = vec3(3.6, 1.9, 0.4);
uniform vec3 light_from = vec3(-0.5, 0.75, 0.45);
uniform float shade_until = 0.18;
uniform float bright_from = 0.74;
uniform float glint_from = 0.985;
uniform float rim_from = 0.72;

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
	tone = mix(tone, glint, cut(glint_from, dot(n, normalize(from + VIEW))));
	tone = mix(tone, rim, cut(rim_from, 1.0 - dot(n, VIEW)) * (1.0 - cut(shade_until, toward)));
	ALBEDO = mix(tone, hot, heat);
}
