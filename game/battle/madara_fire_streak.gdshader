shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// One long pale streak that shoots out of the fire: a lens with an orange rim. UV: y from its tail (1) to its head (0).
uniform vec3 colour_core : source_color;
uniform vec3 colour_orange : source_color;

void fragment() {
	float v = 1.0 - UV.y;
	float half_wide = sin(3.1416 * pow(v, 1.4));
	float x = abs(UV.x * 2.0 - 1.0);
	if (x > half_wide) {
		discard;
	}
	ALBEDO = mix(colour_core * 1.15, colour_orange, smoothstep(0.62, 0.7, x / max(half_wide, 0.001)));
}
