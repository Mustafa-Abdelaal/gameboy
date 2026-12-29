shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// The thin ring that runs out from Mash's shield when it hits. `progress` 0 to 1 is its whole life.
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec3 core : source_color = vec3(0.95, 0.97, 1.0);
uniform vec3 edge : source_color = vec3(0.62, 0.5, 1.0);
uniform float glow = 2.2;
uniform float start_size = 0.35;
uniform float width_from = 0.09;
uniform float width_to = 0.025;

void fragment() {
	float out_from_middle = length(UV - vec2(0.5)) * 2.0;
	float run = 1.0 - pow(1.0 - progress, 3.0);
	float radius = mix(start_size, 0.9, run);
	float width = mix(width_from, width_to, run);
	float away = abs(out_from_middle - radius) / width;
	float line = 1.0 - smoothstep(0.35, 1.0, away);
	float halo = 1.0 - smoothstep(0.0, 3.0, away);
	float fade = 1.0 - smoothstep(0.55, 1.0, progress);
	ALBEDO = mix(edge, core, line) * glow;
	ALPHA = clamp(line + halo * halo * 0.35, 0.0, 1.0) * fade * step(out_from_middle, 1.0);
}
