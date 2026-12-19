shader_type spatial;
// Darkness and smoke: a soft dark blot (0), or a churning puff of smoke (1). Blends over the picture.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform int kind = 0;
uniform bool billboard = true;
uniform vec4 color_a : source_color = vec4(0.02, 0.0, 0.05, 1.0);
uniform vec4 color_b : source_color = vec4(0.15, 0.08, 0.3, 1.0);
uniform float falloff = 1.5;
uniform float detail = 3.0;
uniform float speed = 0.5;
uniform float view_push = 0.0;

void vertex() {
	if (billboard) {
		vec3 centre = MODELVIEW_MATRIX[3].xyz;
		VERTEX = centre + vec3(VERTEX.xy * length(MODEL_MATRIX[0].xyz), 0.0);
		VERTEX -= normalize(VERTEX) * view_push;
	} else {
		VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	}
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = pow(clamp(1.0 - r, 0.0, 1.0), falloff);
	float lit = 0.0;
	if (kind == 1) {
		vec2 q = p * detail + vec2(0.0, fx_age * speed);
		float n = gfx_noise(q) * 0.55 + gfx_noise(q * 2.3 - fx_age * speed) * 0.3 + gfx_noise(q * 5.1) * 0.15;
		a = smoothstep(0.25, 0.75, n + (1.0 - r) * 0.6 - 0.35 - fx_progress * 0.25) * (1.0 - smoothstep(0.55, 1.0, r));
		lit = smoothstep(0.35, 0.8, n + p.y * -0.25);
	}
	ALBEDO = mix(color_a.rgb, color_b.rgb, lit);
	ALPHA = clamp(a * fx_fade * color_a.a, 0.0, 1.0);
}
