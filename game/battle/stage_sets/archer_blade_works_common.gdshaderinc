// Shared by the shaders of Archer's sword wasteland (content/presentation/stage_sets/archer_unlimited_blade_works.tscn).
// Outside the dome that bursts from Archer only the dim storm and ground show: every part asks `outside_dome`. The storm sky is here too, so
// that gears can be lost in the very clouds behind them.
instance uniform float opened : instance_index(0) = 1.0;            // 0 nothing there yet, 1 it all stands
instance uniform vec3 burst_at : instance_index(1) = vec3(0.0);     // Archer, in the world

const float DOME_FULL = 0.9;    // at this share the dome is past every corner of the picture
const float DOME_FIRST = 0.3;   // its size as it appears, in half screen heights
const float DOME_GROW = 1.3;    // what it gains while it is seen: fast, then slower
const float DOME_REACH = 5.3;   // and in the very end, to be past the corners at DOME_FULL
const float DOME_WIDE = 0.82;   // a little wider than tall

float dome_radius(float share) {
	float done = clamp(share / DOME_FULL, 0.0, 1.0);
	return DOME_FIRST + DOME_GROW * pow(done, 0.6) + DOME_REACH * pow(done, 12.0);
}

// How far `view_at` (view space) is from the dome's middle on the screen, in half screen heights.
vec2 from_burst(vec3 view_at, mat4 view, mat4 projection) {
	vec3 middle = (view * vec4(burst_at, 1.0)).xyz;
	vec2 way = view_at.xy / max(-view_at.z, 0.01) - middle.xy / max(-middle.z, 1.0);
	return way * abs(projection[1][1]) * vec2(DOME_WIDE, 1.0);
}

bool outside_dome(vec3 view_at, mat4 view, mat4 projection) {
	if (opened >= DOME_FULL) {
		return false;
	}
	return opened <= 0.0 || length(from_burst(view_at, view, projection)) > dome_radius(opened);
}

uniform float outside_light = 0.42;              // how bright sky and ground are there
uniform sampler2D cloud_map : filter_linear_mipmap, repeat_enable;
uniform float cloud_low = 0.32;                  // the darkest and the lightest the picture gets
uniform float cloud_high = 0.92;
uniform float cloud_soft = 2.4;                   // how much of the finest grain is left out
uniform vec3 cloud_dark : source_color = vec3(0.13, 0.075, 0.07);
uniform vec3 cloud_cool : source_color = vec3(0.24, 0.19, 0.25);
uniform vec3 cloud_mid : source_color = vec3(0.36, 0.21, 0.17);
uniform vec3 cloud_lit : source_color = vec3(0.72, 0.4, 0.25);
uniform vec3 cloud_hot : source_color = vec3(0.82, 0.55, 0.36);
uniform vec3 glow_way = vec3(0.15, 0.2, -1.0);   // where the light stands behind the clouds, mirrored to both ends of the set
uniform float cloud_drift = 0.01;

float cloud_at(vec2 p) {
	return clamp((texture(cloud_map, p, cloud_soft).r - cloud_low) / (cloud_high - cloud_low), 0.0, 1.0);
}

// The wasteland seen from high above: brown haze drawn out from the middle, `p` metres from it.
uniform vec3 above_haze : source_color = vec3(0.36, 0.21, 0.15);

vec3 land_from_above(vec2 p, float time) {
	float far = length(p);
	vec2 spoke = p / max(far, 0.001);
	float rays = cloud_at(spoke * 0.8 + far * 0.006);
	float haze = smoothstep(0.3, 0.8, rays * 0.55 + cloud_at(p * 0.016 + time * 0.004) * 0.45);
	return above_haze * (0.55 + 0.6 * haze) * mix(1.0, 0.75, smoothstep(40.0, 120.0, far));
}

// The storm sky in direction `way` (in the set's own axes).
vec3 storm_sky(vec3 way, float time) {
	vec3 sun = normalize(glow_way);
	vec3 mirrored = vec3(way.x, way.y, -abs(way.z));
	float near = max(dot(mirrored, sun), 0.0);
	// Thick layers lying on a ceiling, so they draw together towards the horizon.
	vec2 ceiling = way.xz / (abs(way.y) + 0.55);
	float slow = time * cloud_drift;
	float warp = cloud_at(ceiling * 0.19 + vec2(0.4, 0.0));
	vec2 p = ceiling * vec2(0.27, 0.4) + warp * vec2(0.09, 0.06) + vec2(slow, 0.0);
	// Streaks outwards from the light, faded where they would all meet.
	vec3 right = normalize(cross(sun, vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(right, sun);
	vec2 around = vec2(dot(mirrored, right), dot(mirrored, up));
	float out_by = length(around);
	vec2 spoke = around / max(out_by, 0.001);
	float streak = mix(0.5, cloud_at(spoke * 0.4 + out_by * vec2(0.12, 0.09) - vec2(slow, 0.0)), smoothstep(0.05, 0.4, out_by));
	float body = cloud_at(p) * 0.62 + cloud_at(p * 2.3 + vec2(0.31, 0.0)) * 0.16 + streak * 0.22;
	// A step towards the light: where the cloud thins out that way, its underside catches it.
	vec2 towards = p + normalize(vec2(-ceiling.x * 0.5, -ceiling.y * 0.5 - 1.0)) * vec2(0.035, 0.06);
	float there = cloud_at(towards) * 0.62 + cloud_at(towards * 2.3 + vec2(0.31, 0.0)) * 0.16 + streak * 0.22;
	float rim = smoothstep(-0.02, 0.22, body - there);
	float glow = pow(near, 6.0);
	float thick = smoothstep(0.3, 0.75, body);
	float gap = 1.0 - smoothstep(0.22, 0.58, body);
	vec3 color = mix(cloud_cool, cloud_mid, smoothstep(0.0, 0.8, glow + 0.55 * (1.0 - thick)));
	color = mix(color, cloud_dark, thick * (0.9 - glow * 0.5));
	color = mix(color, cloud_lit, clamp(rim * (0.12 + glow * 0.9) + gap * glow * 0.5, 0.0, 1.0));
	color = mix(color, cloud_hot, clamp(gap * pow(near, 14.0) * 0.9 + rim * pow(near, 14.0) * 0.7, 0.0, 1.0));
	return mix(color, cloud_dark, smoothstep(0.4, 0.95, way.y) * 0.3);
}
