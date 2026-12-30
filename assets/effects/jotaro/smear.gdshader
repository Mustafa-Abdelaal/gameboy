shader_type spatial;
// The smear a fist leaves behind it: thin torn streaks, white at the fist (UV.x = 1), purple behind.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
uniform float seed = 0.0;
uniform float share = 1.0;
uniform vec4 colour : source_color = vec4(0.55, 0.3, 1.0, 1.0);

float hash(float n) { return fract(sin(n * 91.17) * 43758.5); }

void fragment() {
	float across = abs(UV.y - 0.5) * 2.0;
	float row = floor(UV.y * 9.0 + seed * 3.0);
	float starts = hash(row + seed) * 0.55;
	float streak = smoothstep(starts, starts + 0.35, UV.x) * smoothstep(1.0, 0.94, UV.x);
	float thin = 1.0 - smoothstep(0.55, 0.95, abs(fract(UV.y * 9.0 + seed * 3.0) - 0.5) * 2.0);
	float body = (1.0 - smoothstep(0.5 * UV.x, UV.x, across)) * streak;
	float a = body * mix(0.55, 1.0, thin);
	vec3 c = mix(colour.rgb, vec3(1.0), smoothstep(0.45, 0.95, UV.x) * thin);
	ALBEDO = c * 1.3;
	ALPHA = clamp(a * share, 0.0, 1.0) * 0.85;
}
