// Where each piece of a swarm is, from its four random numbers (INSTANCE_CUSTOM). Motions:
// 0 spiral in to the centre, 1 torn off the floor and thrown to `target`, 2 burst out and fall,
// 3 circle the centre while rising.
#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform int motion = 0;
uniform float radius_min = 2.0;
uniform float radius_max = 5.0;
uniform float end_radius = 0.3;
uniform float height_min = 0.0;
uniform float height_max = 1.0;
uniform float turns = 1.0;
uniform float pull_power = 2.0;
uniform float stagger = 0.4;
// Above 0: each piece repeats its trip this many times a second (a steady stream).
uniform float loop_rate = 0.0;
uniform vec3 target = vec3(0.0, 3.0, 0.0);
uniform float burst_speed = 6.0;
uniform float burst_drag = 2.0;
uniform float fall = 4.0;
uniform float floor_y = -100.0;
uniform float upward_bias = 0.0;
uniform float size_min = 0.05;
uniform float size_max = 0.2;

float swarm_u(vec4 r) {
	if (loop_rate > 0.0) {
		return fract(fx_age * loop_rate + r.x);
	}
	return clamp((fx_progress - r.x * stagger) / max(1.0 - stagger, 0.001), 0.0, 1.0);
}

vec3 swarm_pos(vec4 r, float u) {
	float ang = r.z * TAU;
	float rad = mix(radius_min, radius_max, r.y);
	float h = mix(height_min, height_max, r.w);
	if (motion == 0) {
		float k = pow(u, pull_power);
		float rr = mix(rad, end_radius, k);
		float a = ang + turns * TAU * k + fx_age * 0.4;
		return vec3(cos(a) * rr, h * (1.0 - k), sin(a) * rr);
	}
	if (motion == 1) {
		float k = pow(u, pull_power);
		vec3 from = vec3(cos(ang) * rad, h * 0.15, sin(ang) * rad);
		float a = turns * TAU * k;
		vec3 rel = mix(from - target, vec3(0.0), k);
		rel.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * rel.xz;
		vec3 pos = target + rel;
		pos.y += sin(k * PI) * h * 0.5 + smoothstep(0.0, 0.25, u) * 0.35 * r.w * (1.0 - k);
		return pos;
	}
	if (motion == 2) {
		float z = r.w * 2.0 - 1.0;
		vec3 dir = vec3(cos(ang) * sqrt(1.0 - z * z), z, sin(ang) * sqrt(1.0 - z * z));
		dir.y = mix(dir.y, abs(dir.y), upward_bias);
		float t = max(fx_age - r.x * stagger, 0.0);
		vec3 pos = dir * burst_speed * mix(0.35, 1.0, r.y) * (1.0 - exp(-burst_drag * t)) / burst_drag;
		pos.y -= fall * t * t * 0.5;
		pos.y = max(pos.y, floor_y + 0.05 * r.x);
		return pos;
	}
	float a = ang + fx_age * turns * TAU * mix(0.6, 1.4, r.x);
	return vec3(cos(a) * rad, h + u * (height_max - height_min), sin(a) * rad);
}

// 0 before it starts and after it arrives, so no piece pops in or piles up.
float swarm_alive(float u) {
	if (motion == 2) {
		return 1.0 - smoothstep(0.65, 1.0, u);
	}
	return smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.85, 1.0, u));
}
