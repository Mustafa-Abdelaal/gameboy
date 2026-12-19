shader_type spatial;
// Bends the picture behind the singularity toward its centre (the solid scene only: Godot's screen
// copy holds no see-through effects, so set render_priority -1 on the material).
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength = 0.08;
uniform float swirl = 0.6;
uniform vec4 tint : source_color = vec4(0.7, 0.55, 1.0, 1.0);

void vertex() {
	vec3 centre = MODELVIEW_MATRIX[3].xyz;
	VERTEX = centre + vec3(VERTEX.xy * length(MODEL_MATRIX[0].xyz), 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float pull = pow(1.0 - r, 2.0) * smoothstep(0.0, 0.25, r) * fx_fade;
	float a = pull * swirl * 4.0;
	vec2 dir = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p;
	vec2 uv = SCREEN_UV + vec2(dir.x, -dir.y) * pull * strength * 4.0;
	ALBEDO = texture(screen_tex, uv).rgb * mix(vec3(1.0), tint.rgb, pull);
	ALPHA = smoothstep(1.0, 0.7, r);
}
