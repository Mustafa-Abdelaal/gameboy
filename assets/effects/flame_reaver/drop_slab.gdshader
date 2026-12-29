shader_type spatial;
// Slabs of floor (drop_slabs.obj) that the blow kicks up around the landing place and that sink back in the end.
// UV.x is a random number per slab, UV.y how high the point stands on it.
render_mode unshaded, depth_draw_opaque, cull_disabled, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"
#include "res://assets/effects/flame_reaver/drop_noise.gdshaderinc"

uniform vec4 color_stone : source_color = vec4(0.075, 0.065, 0.105, 1.0);
uniform vec4 color_top : source_color = vec4(0.26, 0.22, 0.35, 1.0);
uniform vec4 color_light : source_color = vec4(0.5, 0.12, 1.0, 1.0);
uniform float depth = 1.9;     // metres under the floor where they start and end
uniform float sink_at = 1.15;  // seconds
uniform float sink_for = 0.5;

varying vec3 way;
varying vec3 at;

void vertex() {
	float t = max(fx_age - UV.x * 0.07, 0.0);
	float up = 1.0 - exp(-t * 26.0) * cos(t * 16.0);
	float down = smoothstep(0.0, 1.0, (fx_age - sink_at - UV.x * 0.2) / sink_for);
	VERTEX.y -= depth * clamp(1.0 - up + down * down, 0.0, 1.0);
	way = NORMAL;
	at = VERTEX;
}

void fragment() {
	vec3 n = normalize(way);
	n = FRONT_FACING ? n : n;
	vec3 to_light = normalize(vec3(-at.x, 0.7, -at.z));
	float facing = clamp(dot(n, to_light), 0.0, 1.0);
	float heat = exp(-fx_age * 1.4) * exp(-length(at.xz) * 0.32);
	float grain = drop_noise(at.xz * 7.0 + at.y * 5.0) * 0.5 + 0.75;
	float crack = 1.0 - smoothstep(0.0, 0.035, abs(drop_noise(at.xz * 2.3 + at.y * 3.1 + UV.x * 9.0) - 0.5));
	float grit = drop_noise(at.xz * 23.0 + at.y * 19.0);
	ALBEDO = mix(color_stone.rgb, color_top.rgb, clamp(n.y, 0.0, 1.0)) * grain * mix(0.65, 1.25, grit) + color_light.rgb * crack * heat * 1.6 + color_light.rgb * (facing * 1.7 + 0.25 * exp(-max(at.y, 0.0) * 4.0)) * heat;
}
