shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, blend_mix, depth_draw_never;
// The floor lit by the fire: orange before the wall, nearly white where the jet hits it.
uniform sampler2D petals : filter_linear_mipmap, repeat_enable;
uniform vec3 colour_core : source_color;
uniform vec3 colour_gold : source_color;
uniform vec3 colour_orange : source_color;
uniform vec3 colour_deep : source_color;
uniform float time_s = 0.0;
// The plane in metres, where the jet hits it (metres from its middle, +y to the enemies) and how wide it burns there.
uniform vec2 size = vec2(20.0);
uniform vec2 hit = vec2(0.0);
uniform float hit_metres = 1.0;
uniform float hit_strength = 0.0;
uniform float strength = 0.0;
// How white it burns where the stream lands (0 = the fire's own pale yellow).
uniform float white = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 m = p * size * 0.5;
	float n = texture(petals, m / vec2(22.0, 6.0) + vec2(0.0, time_s * 0.25)).g;
	float lit = (1.0 - smoothstep(0.3, 1.0, length(p) + (n - 0.5) * 0.25)) * strength;
	vec2 from = (m - hit) / vec2(1.0, 1.7);
	float hot = (1.0 - smoothstep(0.15, 1.0, length(from) / hit_metres + (n - 0.5) * 0.35)) * hit_strength;
	vec3 c = mix(colour_deep, colour_orange, smoothstep(0.4, 0.8, n));
	c = mix(c, colour_gold, smoothstep(0.1, 0.4, hot));
	ALBEDO = mix(c, mix(colour_core * 1.4, vec3(1.9, 1.75, 1.45), white), smoothstep(0.3, 0.65, hot));
	ALPHA = clamp(max(lit, hot * 1.6), 0.0, 1.0);
}
