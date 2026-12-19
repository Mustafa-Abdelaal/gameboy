shader_type spatial;
// A blade of light along the node's own +Y axis: it starts at the node and is as long as the node's
// scale, turned around that axis to face the camera. Hot core, coloured halo, light running along it.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform vec4 color_a : source_color = vec4(1.0, 0.97, 0.85, 1.0);
uniform vec4 color_b : source_color = vec4(1.0, 0.68, 0.18, 1.0);
uniform vec4 color_c : source_color = vec4(0.2, 0.5, 1.0, 1.0);
uniform float intensity = 2.0;
// Full width as a share of the length, and the white core's share of that width.
uniform float width = 0.2;
uniform float core = 0.22;
// Where (0 foot, 1 end) the point starts to close, and over how much the foot opens.
uniform float tip_start = 0.82;
uniform float foot = 0.08;
uniform float flow = 2.5;
uniform float detail = 6.0;
uniform float ripple = 0.35;

void vertex() {
	vec3 base = MODELVIEW_MATRIX[3].xyz;
	vec3 axis = mat3(MODELVIEW_MATRIX) * vec3(0.0, 1.0, 0.0);
	float len = length(axis);
	vec3 side = cross(axis, -(base + axis * 0.5));
	side /= max(length(side), 0.0001);
	VERTEX = base + axis * (VERTEX.y + 0.5) + side * VERTEX.x * len * width;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float x = (UV.x - 0.5) * 2.0;
	float v = 1.0 - UV.y;
	float n = gfx_noise(vec2(x * 2.0, v * detail - fx_age * flow)) * 0.65
			+ gfx_noise(vec2(x * 6.0, v * detail * 3.0 - fx_age * flow * 2.0)) * 0.35;
	float shape = smoothstep(0.0, foot, v) * sqrt(clamp((1.0 - v) / max(1.0 - tip_start, 0.001), 0.0, 1.0));
	float w = max(shape * (1.0 + (n - 0.5) * ripple * 2.0), 0.001);
	float d = abs(x) / w;
	float hot = exp(-pow(d / core, 2.0));
	float body = exp(-pow(d / (core * 2.6), 2.0));
	float halo = pow(clamp(1.0 - d, 0.0, 1.0), 2.0) * (0.35 + n * 0.9);
	vec3 col = mix(color_c.rgb, color_b.rgb, clamp(body, 0.0, 1.0));
	col = mix(col, color_a.rgb, clamp(hot, 0.0, 1.0));
	ALBEDO = col * intensity * (1.0 + hot);
	ALPHA = clamp(max(max(hot, body * 0.75), halo * 0.7) * step(0.002, shape) * fx_fade, 0.0, 1.0);
}
