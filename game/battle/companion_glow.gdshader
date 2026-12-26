shader_type spatial;
// The glow around the outline of a companion (CompanionLook.glow_*): light added on top of its own materials, strongest
// where the surface turns away from the camera. It has the same holes as the body while that dissolves.
render_mode unshaded, blend_add, cull_back, shadows_disabled;

#include "res://game/battle/dissolve.gdshaderinc"

uniform vec4 glow_color : source_color = vec4(1.0);
uniform float glow_strength = 1.0;
uniform float glow_narrowness = 3.0;


void vertex() {
	v_dissolve_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}


void fragment() {
	if (dissolve > 0.0 && dissolve_margin() < 0.0) {
		discard;
	}
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), glow_narrowness);
	ALBEDO = glow_color.rgb * glow_strength;
	ALPHA = edge;
}
