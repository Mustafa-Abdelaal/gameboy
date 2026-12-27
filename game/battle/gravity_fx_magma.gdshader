shader_type spatial;
// A dome of boiling light: a white-yellow heart, a red skin with bright veins that crawl over it, a glowing outline.
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform vec3 color_heart : source_color = vec3(1.0, 0.9, 0.55);
uniform vec3 color_skin : source_color = vec3(0.85, 0.08, 0.14);
uniform vec3 color_deep : source_color = vec3(0.3, 0.0, 0.05);
uniform vec3 color_vein : source_color = vec3(1.0, 0.7, 0.6);
uniform float heart_energy = 2.2;
uniform float vein_energy = 2.0;
uniform float heart_size = 0.45;  // share of the ball's radius
uniform float heart_low = 0.25;   // how far below its middle the heart sits, share of the radius
uniform float veins = 7.0;        // round the ball
uniform float vein_sharp = 9.0;
uniform float crawl = 0.15;
uniform float opacity = 1.0;
uniform float floor_fade = 0.2;

varying float high;
varying vec3 skin;
varying vec3 centre;
varying float radius;

void vertex() {
	high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	skin = VERTEX * 2.0;
	centre = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	radius = length(MODEL_MATRIX[0].xyz) * 0.5;
}

float ridge(vec2 p, float period) {
	float bend = gfx_ring_noise(p * 2.0 + 7.0, period * 2.0) * 0.7;
	float n = gfx_ring_noise(vec2(p.x, p.y + bend), period);
	return pow(1.0 - abs(n * 2.0 - 1.0), vein_sharp);
}

void fragment() {
	vec3 s = normalize(skin);
	float ang = atan(s.z, s.x) / TAU + 0.5;
	float around = floor(veins);
	vec2 p = vec2(ang * around, s.y * around * 0.5 + fx_age * crawl);
	float web = max(ridge(p, around), 0.7 * ridge(p * 2.0 + vec2(0.0, 3.0 - fx_age * crawl), around * 2.0));
	float blotch = gfx_ring_noise(p * 2.0 + vec2(0.0, fx_age * crawl * 2.0), around * 2.0);
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	// Where the line of sight passes the heart, seen flat on the screen.
	vec2 off = (VERTEX.xy - centre.xy * (VERTEX.z / centre.z)) / radius + vec2(0.0, heart_low);
	float heart = exp(-pow(length(off) / heart_size, 2.0));
	vec3 col = mix(color_deep, color_skin, 0.35 + 0.65 * blotch);
	col += color_vein * web * vein_energy;
	col += color_skin * pow(1.0 - facing, 3.0) * 2.5;
	col = mix(col, color_heart * heart_energy, clamp(heart * (0.75 + 0.5 * blotch), 0.0, 1.0));
	ALBEDO = col;
	ALPHA = opacity * fx_fade * smoothstep(0.0, floor_fade, high);
}
