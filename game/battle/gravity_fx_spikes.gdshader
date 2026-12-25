shader_type spatial;
// Crystal shards bursting out of the floor: layout 0 a lane running along +Z (a wave), layout 1 a
// crown round the centre. Each one shoots up when the front reaches it, holds, then sinks back.
// The layer's `mesh` is one shard a metre tall, baked by tools/hsr/bake_crystal_meshes.gd.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"
#include "res://game/battle/gravity_fx_shard.gdshaderinc"

uniform int layout = 0;
// Lane: where it starts and ends along +Z and its half width at each end.
uniform float lane_from = 1.0;
uniform float lane_to = 10.0;
uniform float width_from = 0.3;
uniform float width_to = 2.0;
// Share of the half width kept free down the middle, so a camera or a hero can stand there.
uniform float side_gap = 0.0;
// Crown: the ring's inner and outer radius.
uniform float radius_min = 1.0;
uniform float radius_max = 2.0;
// The part of the ring that has shards, in turns (0 = +X, 0.25 = the front, +Z): 0 to 1 is all round.
uniform float arc_from = 0.0;
uniform float arc_to = 1.0;
// Seconds the front takes from first spike to last, then each spike's own times.
uniform float travel_time = 0.8;
uniform float grow_time = 0.14;
uniform float hold_time = 0.6;
uniform float sink_time = 0.4;
uniform float height_min = 0.4;
uniform float height_max = 1.6;
// Times the shard's own width, and how uneven that is from shard to shard.
uniform float thickness = 1.0;
uniform float thickness_spread = 0.35;
uniform float lean = 0.5;
// Share of the shard's height that stays in the ground, so a pointed foot doesn't show.
uniform float bury = 0.0;

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	vec2 at;
	vec2 out_dir;
	float share;
	float high = mix(height_min, height_max, r.w * r.w);
	if (layout == 0) {
		share = r.x;
		float side = r.y * 2.0 - 1.0;
		side = (side < 0.0 ? -1.0 : 1.0) * mix(side_gap, 1.0, abs(side));
		at = vec2(side * mix(width_from, width_to, share), mix(lane_from, lane_to, share) + (r.z - 0.5) * 0.4);
		out_dir = vec2(side * 0.9, 0.55);
		high *= mix(0.55, 1.15, share) * (1.0 - 0.4 * abs(side) * (1.0 - r.z));
	} else {
		float ang = mix(arc_from, arc_to, r.x) * TAU + r.z * 0.35 * (arc_to - arc_from);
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
	float wide = high * thickness * (1.0 + (fract(r.w * 13.7) - 0.5) * 2.0 * thickness_spread) * min(grow * 1.6, 1.0) * (1.0 - sink * 0.5);
	vec3 pos = rot * (VERTEX * vec3(wide, high * grow, wide));
	pos.y -= (sink + bury) * high;
	vec3 flat_normal = normalize(rot * (NORMAL / vec3(max(wide, 0.001), max(high, 0.001), max(wide, 0.001))));
	VERTEX = (vec3(at.x, 0.0, at.y) + pos + shard_break(flat_normal, UV2.y)) * alive;
	NORMAL = flat_normal;
	TANGENT = normalize(rot * TANGENT);
	BINORMAL = normalize(rot * BINORMAL);
	soft_normal = mat3(MODELVIEW_MATRIX) * (rot * ((COLOR.rgb * 2.0 - 1.0) / vec3(max(wide, 0.001), max(high, 0.001), max(wide, 0.001))));
	edges = CUSTOM1.xyz * mix(wide, high, 0.35);
	UV += vec2(r.w * 5.3, r.y * 3.7);
	pale = step(1.0 - pale_share, fract(r.w * 31.7 + r.y));
	heat = 1.0 - smoothstep(0.0, cool_time, t - grow_time * 0.5);
}

void fragment() {
	if (shard_lost(UV2.y)) {
		discard;
	}
	ALBEDO = shard_colour(NORMAL, VIEW, TANGENT, BINORMAL, UV, UV2);
}
