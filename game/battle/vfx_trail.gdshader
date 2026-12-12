shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
// Ribbon for weapon trails and tracers. UV.x runs along the ribbon (0 = start, 1 = end),
// UV.y across it. `progress` is where the bright head is; the tail behind it fades out.

uniform vec4 color : source_color = vec4(1.0);
uniform vec4 core_color : source_color = vec4(1.0);
uniform float progress = 0.0;
uniform float tail = 0.6;
uniform float fade = 1.0;

void fragment() {
	float along = UV.x;
	float age = (progress - along) / max(tail, 0.001);
	float inside = step(0.0, age) * step(age, 1.0);
	float across = 1.0 - abs(UV.y * 2.0 - 1.0);
	float body = pow(clamp(across, 0.0, 1.0), 0.8);
	float hot = pow(clamp(across, 0.0, 1.0), 3.0) * (1.0 - age);
	float a = inside * pow(1.0 - clamp(age, 0.0, 1.0), 1.4) * body;
	vec3 col = mix(color.rgb, core_color.rgb, clamp(hot * 1.3 + (1.0 - age) * 0.25, 0.0, 1.0));
	ALBEDO = col * (1.0 + hot);
	ALPHA = clamp(a * fade, 0.0, 1.0);
}
