shader_type spatial;
// The cracked wasteland of the sword set: it lies open where the ring of fire has passed.
render_mode specular_disabled, ambient_light_disabled, cull_back;
#include "res://game/battle/stage_sets/blade_works_common.gdshaderinc"

uniform vec3 earth : source_color = vec3(0.44, 0.34, 0.27);
uniform vec3 dust : source_color = vec3(0.66, 0.54, 0.42);
uniform vec3 crack : source_color = vec3(0.17, 0.12, 0.1);
uniform float plate_metres = 1.5;

varying vec3 at;

void vertex() {
	at = VERTEX;
}

// The dried plates: x = how near the border to the next plate is, y = a number of this plate.
vec2 plates(vec2 p) {
	vec2 cell = floor(p);
	float first = 9.0;
	float second = 9.0;
	float number = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			vec2 way = c + vec2(bw_hash(c), bw_hash(c + 17.3)) * 0.9 - p;
			float d = dot(way, way);
			if (d < first) {
				second = first;
				first = d;
				number = bw_hash(c + 5.1);
			} else {
				second = min(second, d);
			}
		}
	}
	return vec2(sqrt(second) - sqrt(first), number);
}

void fragment() {
	float middle = length(at.xz);
	float ring = ring_metres(opened);
	float edge = ring - middle + (bw_noise(at.xz * 1.7) - 0.5) * 1.2;
	if (edge < 0.0) {
		discard;
	}
	vec2 bent = at.xz + (vec2(bw_noise(at.xz * 1.3), bw_noise(at.xz * 1.3 + 9.0)) - 0.5) * 0.7;
	vec2 big = plates(bent / plate_metres);
	vec2 small = plates(bent / (plate_metres * 0.31) + 3.7);
	float soft = fwidth(bent.x) + fwidth(bent.y);
	float wide = bw_noise(at.xz * 0.16);
	float gap = 1.0 - smoothstep(0.0, 0.035 + soft * 0.7, big.x);
	float hair = (1.0 - smoothstep(0.0, 0.06 + soft * 2.2, small.x)) * 0.4 * smoothstep(0.35, 0.6, wide);
	float far = smoothstep(8.0, 34.0, length(VERTEX));  // the lines get too fine to see
	vec3 color = mix(earth, dust, clamp(wide * 0.9 + (big.y - 0.5) * 0.35 + (bw_noise(at.xz * 6.0) - 0.5) * 0.3, 0.0, 1.0));
	color = mix(color, crack, max(gap * 0.85, hair) * mix(1.0, 0.22, far));
	float metres = length(VERTEX);
	float share = smoothstep(air.x, air.y, metres) * air.z;
	ALBEDO = color * (1.0 - share);
	float burning = exp(-edge * 0.9);
	EMISSION = color * shade_color * (1.0 - share) + (through_air(vec3(0.0), at, metres)) + fire_color * (burning + gap * exp(-edge * 0.2) * 0.8);
	ROUGHNESS = 1.0;
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += sun_color * smoothstep(-0.05, 0.6, dot(NORMAL, LIGHT)) * ATTENUATION;
	} else {
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION;
	}
}
