shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// One sheet of the wall of fire. Opaque with holes, so sheets behind it cost nothing where it covers them.
// UV: x along the sheet (0 to 1), y up it (0 = floor). Shape 0 stands across the way, shape 1 along it.
#include "res://game/battle/madara_fire_common.gdshaderinc"

uniform int shape = 0;
uniform float width = 10.0;
uniform float height = 6.0;
uniform float bow = 0.0;
uniform float lean = 0.0;
uniform float tail_z = 0.0;
uniform float tile = 9.0;
uniform float climb = 0.75;
uniform float seed = 0.0;
uniform float heat_bias = 0.0;
// Only spots at least this hot are drawn (the front sheet: separate licks).
uniform float only_above = -1.0;
uniform float erode = 0.0;
uniform vec3 colour_smoke : source_color;

varying float ash_at;

void vertex() {
	float u = UV.x;
	float v = UV.y;
	if (shape == 0) {
		float x = u * 2.0 - 1.0;
		float roll = sin(time_s * 7.0 + u * 23.0 + seed * 9.0) * 0.35 * v;
		VERTEX = vec3(x * width * 0.5, v * height, bow * (1.0 - x * x) + lean * v * v * v + roll);
	} else {
		float rise = 0.14 + 0.86 * pow(u, 1.6);
		VERTEX = vec3(sin(u * 11.0 + time_s * 8.0 + seed) * 0.3 * v, v * height * rise, mix(tail_z, 0.0, u) + lean * v * v * v * u);
	}
}

void fragment() {
	vec2 size = vec2(shape == 0 ? width : abs(tail_z), height);
	vec2 p = UV * size / tile;
	vec4 slow = texture(licks, p * 0.55 + vec2(seed, -time_s * climb * 0.4));
	vec2 warp = slow.ba - 0.5;
	// Picture coordinates: up in the picture is the smaller v, so adding time makes the tongues climb.
	vec2 q = vec2(p.x + seed, -p.y + time_s * climb) + warp * 0.45;
	float big = texture(licks, q).r;
	float small = texture(licks, q * 2.1 + vec2(0.37, time_s * climb * 0.7) - warp * 0.35).g;
	float mottle = texture(licks, q * 4.3 + warp).b - 0.5;
	float side = shape == 0 ? pow(abs(UV.x * 2.0 - 1.0), 4.0) : smoothstep(0.75, 1.0, UV.x) * 0.5;
	float body = 1.18 - 1.25 * pow(UV.y, 1.7) - side + (big - 0.3) * 0.85 + (small - 0.3) * 0.3 + (slow.b - 0.5) * 0.4;
	float gone = erode * (0.6 + slow.a * 1.3 + UV.y * 0.3) - (big - 0.25) * erode * 0.5;
	body -= gone;
	if (body < 0.45) {
		discard;
	}
	float heat = big * 0.85 + small * 0.3 + (slow.a - 0.5) * 0.55 + (1.0 - UV.y) * 0.18 + mottle * 0.22 + heat_bias - erode * 0.45;
	if (heat < only_above) {
		discard;
	}
	vec3 c = fire_colour(heat);
	if (only_above < 0.0) {
		c = mix(colour_edge, c, band(0.55 + small * 0.12, body));
	}
	// Breaking up: the thinning rim turns to smoke.
	float smoky = clamp(erode * 1.4 - 0.25, 0.0, 1.0);
	c = mix(c, mix(colour_edge, colour_smoke * (0.7 + slow.b * 0.4), band(0.55, slow.b + small * 0.3)), smoky * (1.0 - band(0.75 + erode * 0.3, heat + body * 0.2)));
	ALBEDO = c;
}
