shader_type spatial;
// The splash of light where a falling sword strikes the ground: a jagged crown standing on its foot, white, then cyan, then
// blue. INSTANCE_CUSTOM: when, how long, random, unused. The quad stands on the instance's place and always faces the lens.
// It hides behind what stands in front of it, so the enemy is seen being hit.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, skip_vertex_transform, shadows_disabled, fog_disabled;

#include "archer_ult_jagged.gdshaderinc"

uniform float t;
uniform vec3 white : source_color = vec3(0.9, 1.0, 1.0);
uniform vec3 cyan : source_color = vec3(0.0, 0.75, 1.0);
uniform vec3 blue : source_color = vec3(0.02, 0.12, 0.9);

varying float age;
varying float seed;

void vertex() {
	age = (t - INSTANCE_CUSTOM.x) / INSTANCE_CUSTOM.y;
	seed = INSTANCE_CUSTOM.z;
	float grown = mix(0.55, 1.0, 1.0 - pow(1.0 - clamp(age, 0.0, 1.0), 3.0));
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz)) * grown;
	VERTEX = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz + vec3(VERTEX.x * size.x, (VERTEX.y + 0.3) * size.y, 0.0);
}

void fragment() {
	if (age <= 0.0 || age >= 1.0) {
		discard;
	}
	vec2 at = vec2(UV.x - 0.5, 0.8 - UV.y) * vec2(2.0, 1.25);
	at.y *= at.y < 0.0 ? 4.0 : 1.0;
	float left = 1.0 - smoothstep(0.35, 1.0, age);
	float outer = jagged(at / mix(0.75, 1.0, left), seed, 0.45);
	float inner = jagged(at / (0.62 * left + 0.02), seed, 0.3);
	float glow = pow(1.0 - clamp(length(at), 0.0, 1.0), 2.0);
	ALBEDO = (blue * glow * 0.8 + cyan * outer * 1.1 + white * inner * 3.0) * left;
	ALPHA = clamp(outer * 0.7 + inner + glow * 0.3, 0.0, 1.0) * left;
}
