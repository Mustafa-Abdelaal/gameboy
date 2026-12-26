shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, blend_add, depth_draw_never;
// The glow the fire throws on the floor.
uniform sampler2D licks : filter_linear_mipmap, repeat_enable;
uniform vec3 colour : source_color;
uniform float strength = 0.0;
uniform float time_s = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = texture(licks, UV * 2.0 + vec2(0.0, time_s * 0.2)).b;
	float fall = 1.0 - smoothstep(0.35, 1.0, length(p) + (n - 0.5) * 0.35);
	ALBEDO = colour * fall * strength * (0.65 + n * 0.7);
	ALPHA = 1.0;
}
