shader_type spatial;
// A huge blade flying past the lens: slanted bands of blue and white, in from the left, out to the right.
render_mode unshaded, blend_mix, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float share;   // 0 not there, 0.5 fills the picture, 1 gone
uniform float slant = 0.16;
uniform vec3 deep : source_color = vec3(0.0, 0.52, 0.95);
uniform vec3 bright : source_color = vec3(0.03, 0.8, 1.0);
uniform vec3 pale : source_color = vec3(0.88, 0.96, 0.98);

varying vec2 ndc;

void vertex() {
	ndc = VERTEX.xy * 2.0;
	POSITION = vec4(ndc, 1.0, 1.0);
}

void fragment() {
	float x = ndc.x * 0.5 + 0.5;
	float y = 0.5 - ndc.y * 0.5 - x * slant;
	float tip = 0.35 * abs(y - 0.4);
	float in_at = share * 3.2 - 0.1 - tip;
	float out_at = (share - 0.65) * 3.6 - 0.15 + tip;
	float cover = smoothstep(x - 0.02, x + 0.02, in_at) * (1.0 - smoothstep(x - 0.02, x + 0.02, out_at));
	float notch = 0.012 * sin(x * 9.0);
	vec3 color = mix(bright, deep, smoothstep(0.02, 0.12, y) * (1.0 - smoothstep(0.12, 0.3, y)));
	color = mix(color, pale, 1.0 - smoothstep(-0.02, 0.0, y - 0.02 + notch));
	color = mix(color, pale, smoothstep(0.49, 0.51, y + notch) * (1.0 - smoothstep(0.74, 0.8, y)));
	ALBEDO = color;
	ALPHA = cover;
}
