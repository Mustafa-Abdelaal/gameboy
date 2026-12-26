shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_mix, fog_disabled, shadows_disabled;
// Laid over the breather's own materials: against the fire he is a dark shape with an orange rim.
uniform float amount = 0.0;
uniform vec3 dark : source_color = vec3(0.022, 0.008, 0.008);
uniform vec3 rim : source_color = vec3(1.0, 0.45, 0.06);

void fragment() {
	float edge = smoothstep(0.62, 0.72, 1.0 - abs(dot(NORMAL, VIEW)));
	ALBEDO = mix(dark, rim, edge * 0.85);
	ALPHA = amount;
}
