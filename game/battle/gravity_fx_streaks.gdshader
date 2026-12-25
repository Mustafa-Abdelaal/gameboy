shader_type spatial;
// Motes and streaks of light, each stretched along the way it is moving.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_swarm.gdshaderinc"

uniform vec4 color_a : source_color = vec4(1.0, 0.85, 0.6, 1.0);
uniform vec4 color_b : source_color = vec4(0.55, 0.25, 1.0, 1.0);
uniform float intensity = 2.0;
// Length per metre travelled in a fiftieth of the trip, and the longest a streak gets.
uniform float stretch = 1.0;
uniform float max_length = 0.8;
// Streaks closer to the camera than this (metres) fade away, so none smears across a close-up. 0 = off.
uniform float near_fade = 0.0;

varying vec3 tint;
varying float alive;

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	float u = swarm_u(r);
	vec3 pos = swarm_pos(r, u);
	vec3 next = swarm_pos(r, min(u + 0.02, 1.0));
	if (motion == 2) {
		next = pos + vec3(pos.x, pos.y * 0.5, pos.z) * 0.08;
	}
	vec3 centre = (MODELVIEW_MATRIX * vec4(pos, 1.0)).xyz;
	vec3 move = mat3(MODELVIEW_MATRIX) * (next - pos);
	float travelled = length(move);
	float width = mix(size_min, size_max, r.w);
	float len = clamp(travelled * stretch, width, max_length);
	vec3 along = travelled > 0.0001 ? move / travelled : vec3(0.0, 1.0, 0.0);
	vec3 side = normalize(cross(along, normalize(-centre)) + vec3(0.0001, 0.0, 0.0));
	alive = swarm_alive(u) * (motion == 2 ? exp(-fx_age * 1.2) * 1.5 : 1.0);
	if (near_fade > 0.0) {
		alive *= smoothstep(near_fade * 0.6, near_fade, -centre.z);
	}
	tint = mix(color_b.rgb, color_a.rgb, step(0.65, fract(r.y * 7.31)));
	float on = step(0.001, alive * fx_fade);
	VERTEX = centre + (along * VERTEX.y * len + side * VERTEX.x * width) * on;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float a = pow(clamp(1.0 - abs(p.x), 0.0, 1.0), 2.0) * clamp(1.0 - p.y * p.y, 0.0, 1.0);
	ALBEDO = tint * intensity;
	ALPHA = clamp(a * alive * fx_fade, 0.0, 1.0);
}
