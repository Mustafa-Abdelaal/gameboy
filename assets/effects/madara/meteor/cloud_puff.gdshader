shader_type spatial;
render_mode unshaded, fog_disabled, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Balls of cloud on the edge of the hole, pushed outward and rolling over (squares that face the camera; UV2 = place on the ring, own number).
#include "noise.gdshaderinc"

uniform float widest = 1.42;
uniform vec3 white : source_color = vec3(0.95, 0.96, 0.98);
uniform vec3 grey : source_color = vec3(0.62, 0.64, 0.74);
instance uniform float open = 0.0;
instance uniform float fade = 1.0;
instance uniform float gloom = 0.0;

varying float own;
varying float grown;

void vertex() {
	own = UV2.y;
	float turn = UV2.x * TAU;
	float jitter = fract(own * 7.31);
	grown = smoothstep(0.08 + 0.2 * jitter, 0.75, open);
	float r = widest * open + mix(0.05, 0.75, jitter) + 0.12 * open * fract(own * 3.7);
	vec3 middle = vec3(cos(turn) * r, mix(-0.12, 0.42, fract(own * 5.13)) * open, sin(turn) * r);
	float size = mix(0.16, 0.42, fract(own * 11.7)) * mix(0.4, 1.0, grown) * length(MODEL_MATRIX[0].xyz);
	vec3 here = (MODEL_MATRIX * vec4(middle, 1.0)).xyz + (INV_VIEW_MATRIX[0].xyz * (UV.x * 2.0 - 1.0) + INV_VIEW_MATRIX[1].xyz * (UV.y * 2.0 - 1.0)) * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(here, 1.0);
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	vec3 roll = vec3(own * 37.0, own * 91.0 - TIME * 0.12, open * 0.8);
	float bumps = fbm(vec3(at * 2.4, 0.0) + roll, 5);
	float body = 1.0 - length(at) + (bumps - 0.5) * 1.3 - 0.30;
	float lit = at.y * 0.4 + (fbm(vec3(at * 3.1 + 0.25, 0.0) + roll + 5.0, 4) - 0.5) * 2.6;
	ALBEDO = mix(grey, white, smoothstep(-0.45, 0.35, lit)) * mix(1.0, 0.42, gloom);
	ALPHA = smoothstep(0.0, 0.14, body) * grown * fade * 0.92;
}
