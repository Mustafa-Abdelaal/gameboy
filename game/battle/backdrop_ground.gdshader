shader_type spatial;
// The ground of a MoveBackdrop: a dark plain that runs into the colour of the horizon, with one pool of light on it.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform float share = 1.0;
uniform vec4 color_ground : source_color = vec4(0.01, 0.01, 0.03, 1.0);
uniform vec4 color_far : source_color = vec4(0.08, 0.07, 0.2, 1.0);
uniform vec4 color_pool : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float pool_metres = 6.0;
uniform vec3 pool_centre = vec3(0.0);
uniform float grain = 0.5;
uniform float far_metres = 90.0;
uniform float far_from = 0.12;  // shares of far_metres between which the ground becomes the horizon's colour
uniform float far_to = 0.75;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float away = length(at.xz - CAMERA_POSITION_WORLD.xz);
	float rough = gfx_noise(at.xz * 1.7) * 0.5 + gfx_noise(at.xz * 5.1 + 9.0) * 0.3 + gfx_noise(at.xz * 14.0) * 0.2;
	float shade = mix(1.0, 0.35 + 1.3 * rough, grain * (1.0 - smoothstep(12.0, 45.0, away)));
	vec3 col = color_ground.rgb * shade;
	float r = length(at.xz - pool_centre.xz) / pool_metres;
	col += color_pool.rgb * exp(-r * r * 2.2) * (0.55 + 0.45 * shade);
	col = mix(col, color_far.rgb, smoothstep(far_from, far_to, away / far_metres));
	ALBEDO = col;
	ALPHA = share;
}
