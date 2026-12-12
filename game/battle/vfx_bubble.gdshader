shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never;
// Translucent shield bubble: faint body, bright hard rim, `flash` lights it up on a hit.

uniform vec4 color : source_color = vec4(0.5, 0.8, 1.0, 1.0);
uniform float base_alpha = 0.2;
uniform float flash = 0.0;

void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.5);
	ALBEDO = color.rgb;
	ALPHA = clamp(base_alpha + rim * 0.8 + flash, 0.0, 1.0);
}
