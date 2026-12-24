shader_type spatial;
// Impact frame (B25), the paper: a full-screen quad with radial ink lines around the hit, drawn over
// everything except the pixels where impact_ink.gdshader wrote 1 into the stencil buffer (the fighters).
// The numbers come from the "Impact frame" group of content/presentation/feedback.tres.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
stencil_mode read, compare_not_equal, 1;

uniform vec4 ink : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 paper : source_color = vec4(1.0);
uniform vec2 center = vec2(0.5, 0.5);
uniform float line_count = 110.0;
uniform float line_inner = 0.14;
uniform float line_start_spread = 0.3;
uniform float line_run = 0.0; // how much farther out every line starts right now
uniform float line_width = 0.06;
uniform float line_width_spread = 0.55;
uniform float line_fade = 0.08;

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 d = SCREEN_UV - center;
	d.x *= VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	float turn = (atan(d.y, d.x) / TAU + 0.5) * line_count;
	float id = floor(turn);
	float width = line_width + line_width_spread * hash(id);
	float start = line_inner + line_start_spread * hash(id * 3.1) + line_run;
	float line = step(abs(fract(turn) - 0.5), width * 0.5) * smoothstep(start, start + line_fade, length(d));
	ALBEDO = mix(paper.rgb, ink.rgb, line);
	ALPHA = paper.a;
}
