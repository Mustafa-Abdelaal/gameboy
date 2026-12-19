shader_type spatial;
// Crystal spikes bursting out of the floor: layout 0 a lane running along +Z (a wave), layout 1 a
// crown round the centre. Each one shoots up when the front reaches it, holds, then sinks back.
render_mode unshaded, blend_mix, depth_draw_always, cull_disabled, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"
#include "res://game/battle/gravity_fx_crystal.gdshaderinc"

uniform int layout = 0;
// Lane: where it starts and ends along +Z and its half width at each end.
uniform float lane_from = 1.0;
uniform float lane_to = 10.0;
uniform float width_from = 0.3;
uniform float width_to = 2.0;
// Crown: the ring's inner and outer radius.
uniform float radius_min = 1.0;
uniform float radius_max = 2.0;
// Seconds the front takes from first spike to last, then each spike's own times.
uniform float travel_time = 0.8;
uniform float grow_time = 0.14;
uniform float hold_time = 0.6;
uniform float sink_time = 0.4;
uniform float height_min = 0.4;
uniform float height_max = 1.6;
uniform float thickness = 0.16;
uniform float lean = 0.5;

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	vec2 at;
	vec2 out_dir;
	float share;
	float high = mix(height_min, height_max, r.w * r.w);
	if (layout == 0) {
		share = r.x;
		float side = r.y * 2.0 - 1.0;
		at = vec2(side * mix(width_from, width_to, share), mix(lane_from, lane_to, share) + (r.z - 0.5) * 0.4);
		out_dir = vec2(side * 0.9, 0.55);
		high *= mix(0.55, 1.15, share) * (1.0 - 0.4 * abs(side) * (1.0 - r.z));
	} else {
		float ang = r.x * TAU + r.z * 0.35;
		share = r.z;
		out_dir = vec2(cos(ang), sin(ang));
		at = out_dir * mix(radius_min, radius_max, r.y);
	}
	float t = fx_age - share * travel_time;
	float x = clamp(t / max(grow_time, 0.001), 0.0, 1.0);
	float grow = 1.0 - pow(1.0 - x, 3.0) + sin(x * PI) * 0.22;
	float sink = smoothstep(0.0, max(sink_time, 0.001), t - hold_time - r.z * 0.2);
	float alive = step(0.0, t) * (1.0 - step(0.999, sink));
	float tilt = lean * (0.5 + 0.8 * r.y);
	vec3 up = normalize(vec3(out_dir.x * tilt, 1.0, out_dir.y * tilt));
	vec3 side_axis = normalize(cross(up, vec3(sin(r.z * TAU), 0.0, cos(r.z * TAU))));
	mat3 rot = mat3(side_axis, up, cross(side_axis, up));
	float wide = thickness * (0.55 + 0.45 * high / max(height_max, 0.001)) * min(grow * 1.6, 1.0) * (1.0 - sink * 0.5);
	vec3 pos = rot * (VERTEX * vec3(wide, high * grow, wide));
	pos.y -= sink * high;
	VERTEX = (vec3(at.x, 0.0, at.y) + pos) * alive;
	NORMAL = normalize(rot * (NORMAL / vec3(max(wide, 0.001), max(high, 0.001), max(wide, 0.001))));
	heat = 1.0 - smoothstep(0.0, cool_time, t - grow_time * 0.5);
}

void fragment() {
	ALBEDO = crystal_colour(NORMAL, VIEW, COLOR.rgb, UV);
	ALPHA = clamp(fx_fade, 0.0, 1.0);
}
