shader_type spatial;
render_mode unshaded, fog_disabled, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Torn rags of cloud on the edge of the hole, some of them in front of the rock (squares that face the camera; UV2 = place on the ring, own number).
#include "noise.gdshaderinc"

uniform float widest = 1.62;
uniform vec3 white : source_color = vec3(0.95, 0.96, 0.98);
uniform vec3 grey : source_color = vec3(0.62, 0.64, 0.74);
instance uniform float open = 0.0;
instance uniform float fade = 1.0;
instance uniform float gloom = 0.0;
instance uniform float wall = 1.0;

varying float own;
varying float grown;

void vertex() {
	own = UV2.y;
	float turn = UV2.x * TAU;
	float jitter = fract(own * 7.31);
	grown = smoothstep(0.08 + 0.2 * jitter, 0.75, open);
	float r = widest * open + mix(-0.30, 0.35, jitter);
	vec3 middle = vec3(cos(turn) * r, mix(-0.10, 0.30, fract(own * 5.13)) * open, sin(turn) * r);
	float size = mix(0.22, 0.50, fract(own * 11.7)) * mix(0.4, 1.0, grown) * length(MODEL_MATRIX[0].xyz);
	vec3 here = (MODEL_MATRIX * vec4(middle, 1.0)).xyz + (INV_VIEW_MATRIX[0].xyz * (UV.x * 2.0 - 1.0) + INV_VIEW_MATRIX[1].xyz * (UV.y * 2.0 - 1.0) * 0.36) * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(here, 1.0);
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	vec3 roll = vec3(own * 37.0, own * 91.0 - TIME * 0.05, open * 0.4);
	// long and flat, thin towards the ends, with hooks
	float bent = at.y + (fbm(vec3(at.x * 1.6, 0.0, 0.0) + roll, 3) - 0.5) * 1.6;
	float torn = fbm(vec3(at.x * 3.0, at.y * 1.6, 0.0) + roll + 3.0, 5) - 0.5;
	float body = 0.20 * (1.0 - at.x * at.x) - abs(bent) + torn * 1.15;
	float lit = bent * 0.8 + torn * 1.5;
	ALBEDO = mix(grey, white, smoothstep(-0.10, 0.02, lit)) * mix(1.0, 0.42, gloom);
	float rim = 1.0 - max(abs(at.x), abs(at.y));
	ALPHA = smoothstep(0.0, 0.05, body) * smoothstep(0.0, 0.12, rim) * grown * fade * 0.95;
}
