shader_type spatial;
// The light of one shot of Welt's ultimate, laid over the picture like tinted glass: it only darkens.
// `skin` darkens warm, bright places (the face light of a close-up) far more than the rest.
render_mode unshaded, blend_mul, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

#include "welt_plate.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform vec4 glass : source_color = vec4(1.0);
uniform float skin : hint_range(0.0, 1.0) = 0.0;
uniform float press = 0.0; // how hard bright places are pushed down (0 = not at all)
uniform float seconds = 1.0;
uniform float fade_out = 0.0; // seconds the glass takes to clear at the end

void fragment() {
	vec3 seen = texture(screen, SCREEN_UV).rgb;
	float luma = dot(seen, vec3(0.3, 0.5, 0.2));
	float warm = smoothstep(0.02, 0.1, luma) * smoothstep(1.05, 1.35, seen.r / max(seen.b, 0.001));
	vec3 keep = glass.rgb / (1.0 + press * luma);
	keep *= 1.0 - skin * warm;
	float share = fade_out > 0.0 ? smoothstep(seconds, seconds - fade_out, age) : 1.0;
	ALBEDO = mix(vec3(1.0), keep, share);
	ALPHA = 1.0;
}
