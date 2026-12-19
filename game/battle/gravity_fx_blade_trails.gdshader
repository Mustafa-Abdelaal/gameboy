shader_type spatial;
// The wake of light behind each moving sword of a BLADES swarm (same motion numbers, same count and seed).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_blades.gdshaderinc"

uniform vec4 color_a : source_color = vec4(1.0, 0.9, 0.6, 1.0);
uniform vec4 color_b : source_color = vec4(1.0, 0.25, 0.25, 1.0);
uniform float intensity = 2.0;
uniform float trail_length = 3.5;
uniform float trail_width = 0.14;

varying float alive;

void vertex() {
	Sword s = sword_state(INSTANCE_CUSTOM);
	vec3 head = (MODELVIEW_MATRIX * vec4(s.tip - s.dir * blade_length * 0.4, 1.0)).xyz;
	vec3 back = mat3(MODELVIEW_MATRIX) * -s.dir;
	vec3 side = cross(back, normalize(-head));
	side /= max(length(side), 0.0001);
	alive = s.rush * step(0.001, s.size * fx_fade);
	VERTEX = head + (back * (VERTEX.y + 0.5) * trail_length * s.rush + side * VERTEX.x * trail_width) * step(0.001, alive);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float v = 1.0 - UV.y;
	float a = pow(clamp(1.0 - x, 0.0, 1.0), 2.0) * pow(clamp(1.0 - v, 0.0, 1.0), 1.5) * smoothstep(0.0, 0.06, v);
	ALBEDO = mix(color_a.rgb, color_b.rgb, smoothstep(0.0, 0.6, v)) * intensity;
	ALPHA = clamp(a * alive * fx_fade, 0.0, 1.0);
}
