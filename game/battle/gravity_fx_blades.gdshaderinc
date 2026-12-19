// Where each sword of a BLADES / BLADE_TRAILS swarm is. INSTANCE_CUSTOM.x is its place in the order,
// yzw are random. Motions: 0 a ring of hanging swords that can launch away, 1 a volley that flies in,
// sticks in the floor and bursts. A sword is described by its point, the way it points and its size.
#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform int motion = 0;
uniform float blade_length = 1.2;
uniform float appear_seconds = 0.2;
// Ring: swords appear one after another over this long.
uniform float appear_stagger = 0.8;
uniform float ring_radius = 2.0;
uniform float spin = 0.3;
// Ring: how much each sword points out from the centre, and how much down.
uniform float point_out = 1.0;
uniform float point_down = 0.0;
// Ring: seconds after which the swords turn to `leave_dir` and shoot off (99 = never).
uniform float leave_at = 99.0;
uniform float leave_spread = 0.2;
uniform float leave_speed = 30.0;
uniform vec3 leave_dir = vec3(0.0, -1.0, 0.0);
// Volley: landing spots, the way back to where they come from, and the timing.
uniform float radius_min = 0.6;
uniform float radius_max = 1.6;
uniform vec3 from_dir = vec3(-0.6, 1.0, 0.0);
uniform float splay = 0.3;
uniform float from_distance = 8.0;
uniform float land_at = 1.0;
uniform float land_spread = 0.08;
uniform float fall_seconds = 0.3;
uniform float sink = 0.25;
uniform float burst_at = 99.0;

struct Sword {
	vec3 tip;
	vec3 dir;
	float size;
	float flash;
	// How long the wake behind it is, as a share of its full length.
	float rush;
};

Sword sword_state(vec4 r) {
	Sword s;
	s.flash = 0.0;
	s.rush = 0.0;
	if (motion == 0) {
		float a = r.x * TAU + fx_age * spin;
		float ap = clamp((fx_age - r.x * appear_stagger) / appear_seconds, 0.0, 1.0);
		vec3 radial = vec3(cos(a), 0.0, sin(a));
		vec3 dir = normalize(radial * point_out + vec3(0.0, -point_down, 0.0));
		vec3 centre = radial * ring_radius * (1.0 + (1.0 - ap) * (1.0 - ap) * 0.3);
		centre.y += sin(fx_age * 2.2 + r.y * TAU) * 0.06;
		float gone = max(fx_age - leave_at - r.z * leave_spread, 0.0);
		float turn = smoothstep(leave_at - 0.25, leave_at, fx_age - r.z * leave_spread);
		dir = normalize(mix(dir, normalize(leave_dir), turn));
		centre += dir * leave_speed * gone * gone;
		s.dir = dir;
		s.tip = centre + dir * blade_length * 0.5;
		s.size = ap <= 0.0 ? 0.0 : (0.6 + 0.4 * ap) * (1.0 - smoothstep(0.35, 0.55, gone));
		s.flash = (1.0 - ap) + turn * (1.0 - step(0.001, gone)) * 0.5;
		s.rush = smoothstep(0.02, 0.2, gone);
		return s;
	}
	float a = r.x * TAU + (r.y - 0.5) * 0.9;
	float rad = mix(radius_min, radius_max, r.z);
	vec3 outward = vec3(cos(a), 0.0, sin(a));
	vec3 spot = outward * rad;
	vec3 back = normalize(from_dir + outward * splay * (0.5 + r.w));
	float land = land_at - fract(r.x * 5.37 + r.y) * land_spread;
	float start = land - fall_seconds;
	float k = clamp((fx_age - start) / fall_seconds, 0.0, 1.0);
	float ap = clamp((fx_age - start + appear_seconds) / appear_seconds, 0.0, 1.0);
	float after = max(fx_age - land, 0.0);
	float wobble = fx_age >= land ? sin(after * 42.0) * exp(-after * 9.0) * 0.09 : 0.0;
	s.dir = normalize(-back + vec3(outward.z, 0.0, -outward.x) * wobble);
	s.tip = spot - back * sink * step(land, fx_age) + back * from_distance * (1.0 - pow(k, 2.2));
	float burst = clamp((fx_age - burst_at - r.w * 0.08) / 0.18, 0.0, 1.0);
	s.size = ap <= 0.0 ? 0.0 : (0.5 + 0.5 * ap) * (1.0 - smoothstep(0.3, 1.0, burst));
	s.flash = max((1.0 - ap), 0.7 * exp(-after * 18.0) * step(land, fx_age));
	s.flash = max(s.flash, smoothstep(burst_at - 0.2, burst_at, fx_age));
	s.rush = k * (1.0 - smoothstep(0.0, 0.1, after));
	return s;
}
