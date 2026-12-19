shader_type spatial;
// Broken stone torn loose by gravity: dark faces, lit from the side the well is on.
render_mode unshaded, blend_mix, depth_draw_always, cull_back, skip_vertex_transform, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_swarm.gdshaderinc"

uniform vec4 color_dark : source_color = vec4(0.04, 0.02, 0.07, 1.0);
uniform vec4 color_lit : source_color = vec4(0.55, 0.3, 0.9, 1.0);
uniform vec4 color_edge : source_color = vec4(1.0, 0.75, 0.45, 1.0);
uniform float edge_intensity = 1.0;
uniform float tumble = 3.0;

varying float shade;

mat3 turn(vec3 axis, float a) {
	axis = normalize(axis);
	float c = cos(a);
	float s = sin(a);
	float t = 1.0 - c;
	return mat3(
			vec3(t * axis.x * axis.x + c, t * axis.x * axis.y + s * axis.z, t * axis.x * axis.z - s * axis.y),
			vec3(t * axis.x * axis.y - s * axis.z, t * axis.y * axis.y + c, t * axis.y * axis.z + s * axis.x),
			vec3(t * axis.x * axis.z + s * axis.y, t * axis.y * axis.z - s * axis.x, t * axis.z * axis.z + c));
}

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	float u = swarm_u(r);
	mat3 rot = turn(r.yzw - 0.5 + vec3(0.01), r.x * TAU + fx_age * tumble * (r.w - 0.5) * 2.0);
	float size = mix(size_min, size_max, r.w * r.w) * swarm_alive(u) * step(0.001, fx_fade);
	vec3 pos = swarm_pos(r, u) + rot * VERTEX * size;
	vec3 n = normalize(rot * NORMAL);
	shade = clamp(n.y * 0.5 + 0.5, 0.0, 1.0);
	VERTEX = (MODELVIEW_MATRIX * vec4(pos, 1.0)).xyz;
	NORMAL = normalize(mat3(MODELVIEW_MATRIX) * n);
}

void fragment() {
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	ALBEDO = mix(color_dark.rgb, color_lit.rgb, pow(shade, 2.0)) + color_edge.rgb * rim * edge_intensity;
	ALPHA = clamp(fx_fade, 0.0, 1.0);
}
