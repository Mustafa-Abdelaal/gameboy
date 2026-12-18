shader_type spatial;
// The stand-in a mesh without a toon material wears while it dissolves (capsules, glb materials,
// run weapon parts): its own colour, texture and glow, plus the holes of dissolve.gdshaderinc.
render_mode cull_disabled;

#include "res://game/battle/dissolve.gdshaderinc"

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float alpha_cut = 0.0;          // above 0 for materials with see-through parts
uniform vec3 emission : source_color = vec3(0.0);


void vertex() {
	v_dissolve_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}


void fragment() {
	vec4 base = texture(albedo_tex, UV) * albedo;
	if (base.a < alpha_cut) {
		discard;
	}
	ALBEDO = base.rgb;
	EMISSION = emission;
	if (dissolve > 0.0) {
		float margin = dissolve_margin();
		if (margin < 0.0) {
			discard;
		}
		if (margin < dissolve_edge_width) {
			ALBEDO = vec3(0.0);
			EMISSION = dissolve_edge_color.rgb;
		}
	}
}
