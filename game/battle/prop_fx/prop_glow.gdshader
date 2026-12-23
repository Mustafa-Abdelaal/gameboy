shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Glowing lines and rune signs of the things of prop cues: one flat colour from `cold` to `hot`, by `heat`.

#include "res://game/battle/prop_fx/prop_shape.gdshaderinc"

uniform vec3 cold = vec3(1.15, 0.58, 0.1);
uniform vec3 hot = vec3(6.0, 4.0, 1.1);

void vertex() {
	shape(VERTEX, NORMAL, TANGENT, UV, COLOR);
}

void fragment() {
	if (faded(FRAGCOORD.xy)) {
		discard;
	}
	ALBEDO = mix(cold, hot, heat);
}
