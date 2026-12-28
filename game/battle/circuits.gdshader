shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
// The lines of light under the skin of a changed fighter ("Trace On"), laid over the body's own material by ChangedBody.
// The picture is data, not colour: red = how near the middle of a line (1 on it, 0 at `reach` metres), green = the way
// from the wrist (0) to the fingertips and the shoulder (1), blue = 1 where the arm is.

uniform sampler2D mask : hint_default_black, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 line_color : source_color = vec3(0.45, 0.9, 0.76);
uniform vec3 core_color : source_color = vec3(0.53, 1.0, 0.9);
uniform float reach = 0.01;
uniform float line_half = 0.002;
uniform float halo_width = 0.005;
uniform float halo = 0.35;
uniform float wash = 0.15;
uniform float energy = 1.0;
uniform float strength = 1.0; // this mesh against the others: a sleeve lets less light through
uniform float drawn = 1.0; // how far from the wrist the light has run
uniform float level = 0.0; // 1 = as bright as a flare
uniform float pulse = 0.0;
uniform float pulse_phase = 0.0;

void fragment() {
	vec3 m = texture(mask, UV).rgb;
	float away = (1.0 - m.r) * reach;
	float soft = max(fwidth(away), 0.0002);
	float line = 1.0 - smoothstep(line_half - soft, line_half + soft, away);
	float glow = exp(-pow(away / halo_width, 2.0)) * smoothstep(0.0, 0.1, m.r) * halo;
	float lit = m.b * (1.0 - smoothstep(drawn * 1.15 - 0.15, drawn * 1.15, m.g));
	// A slow wave of light that walks out from the wrist.
	float wave = 1.0 - pulse * (0.5 + 0.5 * sin(m.g * 6.2832 - pulse_phase));
	float shine = level * strength * wave;
	ALBEDO = mix(line_color, core_color, line) * mix(1.0, energy, line * clamp(level, 0.0, 1.0));
	ALPHA = clamp((max(line, glow) + wash * level) * shine, 0.0, 1.0) * lit;
}
