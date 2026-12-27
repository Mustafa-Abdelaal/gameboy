shader_type spatial;
// Lightning (Star Rail's picture, laid along the quad) or, without `bolt_share`, a soft streak of blue light.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

instance uniform float strength = 0.0;
uniform sampler2D bolt : filter_linear_mipmap;
uniform float bolt_share = 1.0;
uniform vec3 core : source_color = vec3(0.85, 0.95, 1.0);
uniform vec3 halo : source_color = vec3(0.1, 0.4, 1.0);

void fragment() {
	float line = texture(bolt, UV).r;
	float around = textureLod(bolt, UV, 3.0).r;
	float soft = pow(1.0 - clamp(length(UV * 2.0 - 1.0), 0.0, 1.0), 1.5);
	vec3 lightning = core * smoothstep(0.35, 0.8, line) * 2.0 + halo * around * 1.6;
	vec3 streak = halo * soft * 1.8 + core * pow(soft, 4.0) * 1.5;
	ALBEDO = mix(streak, lightning, bolt_share) * strength;
}
