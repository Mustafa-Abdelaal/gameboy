shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// The thin light pattern that closes round Mash when her own defence goes up: rows of six-sided cells on an open band, not a bubble.
// `progress` 0 to 1 is its whole life: it is drawn from below upwards and dies in the same direction.
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec3 core : source_color = vec3(0.93, 0.95, 1.0);
uniform vec3 edge : source_color = vec3(0.62, 0.5, 1.0);
uniform float glow = 1.8;
uniform vec2 cells = vec2(20.0, 4.0);
uniform float line_width = 0.05;

float hex_line(vec2 p) {
	vec2 step_size = vec2(1.0, 1.7320508);
	vec2 a = mod(p, step_size) - step_size * 0.5;
	vec2 b = mod(p - step_size * 0.5, step_size) - step_size * 0.5;
	vec2 q = abs(dot(a, a) < dot(b, b) ? a : b);
	return 0.5 - max(dot(q, vec2(0.5, 0.8660254)), q.x);
}

void fragment() {
	// a cylinder's side fills the upper half of its texture
	vec2 band = vec2(UV.x, clamp(UV.y * 2.0, 0.0, 1.0));
	float up = 1.0 - band.y;
	float to_line = hex_line(vec2(band.x * cells.x, band.y * cells.y * 1.7320508));
	float line = 1.0 - smoothstep(line_width * 0.4, line_width, to_line);
	float front = progress * 2.2;
	float drawn = smoothstep(up - 0.05, up + 0.1, front) * (1.0 - smoothstep(up + 0.75, up + 1.2, front));
	float running = exp(-pow((front - up) * 7.0, 2.0));
	float soft_ends = smoothstep(0.0, 0.25, up) * smoothstep(0.0, 0.25, 1.0 - up);
	ALBEDO = mix(edge, core, clamp(line * 0.6 + running, 0.0, 1.0)) * glow;
	ALPHA = clamp(line * (0.55 + running) + running * 0.12, 0.0, 1.0) * drawn * soft_ends;
}
