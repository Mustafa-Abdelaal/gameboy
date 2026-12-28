shader_type spatial;
// The faint teal glass round a sword being made: the same model, swollen, bright only at its outline.
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

instance uniform float shown : instance_index(1) = 1.0;
uniform vec3 glass : source_color = vec3(0.1, 0.55, 0.6);
uniform float swell = 0.05;

void vertex() {
	VERTEX = VERTEX * vec3(2.5, 1.02, 1.45) + NORMAL * swell;
}

void fragment() {
	ALBEDO = glass * (pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.5) * 0.4 + 0.02) * shown;
}
