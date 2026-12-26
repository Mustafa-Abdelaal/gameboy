shader_type spatial;
// The flame blades: pale cyan, almost white, with soft ragged fire edges.
// COLOR.r = across the blade, COLOR.g = from the handle to the tip. COLOR.b = 1: the burst round the fist, COLOR.r = from its middle.
render_mode unshaded, cull_disabled, depth_draw_always, shadows_disabled, ambient_light_disabled, blend_mix;
#include "susanoo_common.gdshaderinc"

uniform vec3 middle_color : source_color = vec3(0.70, 0.98, 1.0);
uniform vec3 blade_color : source_color = vec3(0.42, 0.86, 1.0);
uniform vec3 edge_color : source_color = vec3(0.12, 0.40, 1.0);
uniform vec3 burst_middle = vec3(0.0, 0.75, -0.16);
uniform float glow = 1.25;

varying vec3 rest;
varying float birth;
varying float height;
varying vec2 sheet;

void vertex() {
	rest = vec3(UV.x, UV.y, UV2.x);
	birth = UV2.y;
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	sheet = vec2(0.0);
	if (COLOR.b > 0.5) {
		sheet = vec2(VERTEX.z - burst_middle.z, VERTEX.y - burst_middle.y);
		vec4 middle = MODELVIEW_MATRIX * vec4(burst_middle, 1.0);
		middle.xy += sheet * length(MODEL_MATRIX[1].xyz);
		POSITION = PROJECTION_MATRIX * middle;
	}
}

void fragment() {
	float left = left_over(birth, height, rest, going());
	if (left < 0.0) {
		discard;
	}
	float heat;
	if (COLOR.b > 0.5) {
		// long licks that run outward
		float round = atan(sheet.y, sheet.x);
		vec3 p = vec3(vec2(cos(round), sin(round)) * 3.4, COLOR.r * 1.6 - TIME * 1.3);
		float lick = noise3(p + rest) * 0.65 + noise3(p * vec3(2.6, 2.6, 2.0) + 4.0) * 0.35;
		heat = 0.42 + lick * 0.58 - COLOR.r;
	} else {
		float off = abs(COLOR.r * 2.0 - 1.0);
		float body = smoothstep(0.20, 0.30, COLOR.g);
		float torn = cloud(vec3(COLOR.r * 2.0, COLOR.g * 26.0 - TIME * 1.6, TIME * 0.4));
		heat = 1.0 - off - body * (torn * 0.75 - 0.10);
	}
	if (heat < 0.0) {
		discard;
	}
	float mottle = cloud(rest * vec3(1.6, 0.9, 1.6) + vec3(0.0, -TIME * 1.1, 0.0));
	vec3 hot = mix(blade_color, middle_color * glow, smoothstep(0.30, 0.55, mottle));
	ALBEDO = mix(edge_color, hot, smoothstep(0.03, 0.15, heat));
	ALPHA = smoothstep(0.0, 0.07, heat);
}
