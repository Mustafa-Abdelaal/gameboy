shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// One sheet of the wall of fire. Opaque with holes, so sheets behind it cost nothing where it covers them.
// UV: x along the sheet (0 to 1), y up it (0 = floor). Shape 0 stands across the way, shape 1 along it.
// The drawing is laid out as a fan around a point under the middle, so its lobes spread up and outward.
#include "res://game/battle/madara_fire_common.gdshaderinc"

uniform int shape = 0;
uniform float width = 10.0;
uniform float height = 6.0;
uniform float bow = 0.0;
uniform float lean = 0.0;
// How far the lower half rolls out towards the breather.
uniform float belly = 0.0;
uniform float tail_z = 0.0;
uniform float head_z = 0.0;
uniform float tile = 11.0;
uniform float climb = 0.75;
uniform float seed = 0.0;
uniform float heat_bias = 0.0;
uniform float erode = 0.0;
uniform float floor_height = -100.0;

varying float world_y;

void vertex() {
	float u = UV.x;
	float v = UV.y;
	if (shape == 0) {
		float x = u * 2.0 - 1.0;
		float surge = 0.75 + 0.25 * sin(u * 17.0 + time_s * 7.0 + seed * 9.0);
		VERTEX = vec3(x * width * 0.5, v * height, bow * (1.0 - x * x) + lean * v * v * v - belly * sin(v * 2.7) * surge);
	} else {
		VERTEX = vec3(sin(u * 9.0 + time_s * 6.0 + seed) * 0.7 * v, v * height, mix(tail_z, head_z, u) + lean * v * v * v * u);
	}
	world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	if (world_y < floor_height) {
		discard;
	}
	// Seen edge on, a sheet along the way would be a thin streak.
	if (shape == 1 && abs(dot(NORMAL, VIEW)) < 0.3) {
		discard;
	}
	// Redrawn a few times a second, as drawn fire is.
	float t = floor(time_s * 15.0) / 15.0;
	vec2 m = vec2((UV.x - 0.5) * (shape == 0 ? width : abs(head_z - tail_z)), UV.y * height);
	vec4 soft = texture(licks, m / 15.0 + vec2(seed, -t * 0.3));
	vec2 from = m - vec2(0.0, -0.55 * height);
	vec2 q = vec2(atan(from.x, from.y) * height * 1.15 / tile + seed, -length(from) / tile + t * climb) + (soft.ba - 0.5) * 0.14;
	vec4 drawn = texture(licks, q);
	float x = abs(UV.x * 2.0 - 1.0);
	float top = shape == 0 ? 0.98 - 0.2 * x * x - 0.42 * pow(x, 8.0) : 0.3 + 0.62 * sin(3.1416 * clamp(UV.x * 0.84 + 0.08, 0.0, 1.0));
	float body = top - UV.y + (drawn.g - 0.45) * 0.4 + (soft.b - 0.5) * 0.16;
	body -= erode * (0.35 + soft.a * 1.1 + UV.y * 0.6);
	if (body < 0.0) {
		discard;
	}
	float middle = 1.0 - clamp(length(vec2(x, UV.y)), 0.0, 1.0);
	float heat = drawn.r + heat_bias + middle * 0.1 - smoothstep(0.55, 1.0, UV.y) * 0.08 - erode * 0.3;
	// The outline is one band of strong orange; the floor line burns bright.
	heat = mix(0.34, heat, smoothstep(0.035, 0.05, body));
	heat += (1.0 - smoothstep(0.0, 0.1, UV.y + (soft.a - 0.5) * 0.08)) * 0.2;
	ALBEDO = fire_colour(heat);
}
