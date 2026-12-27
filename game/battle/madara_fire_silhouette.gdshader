shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled, shadows_disabled;
// Laid over the materials of the breather and the enemies: against the fire they are dark shapes with an orange rim.
uniform float amount = 0.0;
uniform vec3 dark : source_color = vec3(0.022, 0.008, 0.008);
uniform vec3 rim : source_color = vec3(1.0, 0.45, 0.06);

void fragment() {
	float edge = smoothstep(0.62, 0.72, 1.0 - abs(dot(NORMAL, VIEW)));
	ALBEDO = mix(dark, rim, edge * 0.85);
	ALPHA = amount;
}
