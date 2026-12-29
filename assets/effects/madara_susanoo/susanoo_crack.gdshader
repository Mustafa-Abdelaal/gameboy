shader_type spatial;
// The cracks a blade leaves in the ground: they run out from the blow, glow blue, cool down to dark lines and fade away.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

instance uniform float age = -1.0;
instance uniform float own = 0.0;  // turns the picture, so that no two blows leave the same cracks
uniform float seconds = 1.5;
uniform float glow = 2.6;
uniform sampler2D picture : filter_linear_mipmap, repeat_disable;  // red = the crack, green = its hot heart
uniform vec3 hot_color : source_color = vec3(0.80, 0.97, 1.0);
uniform vec3 glow_color : source_color = vec3(0.16, 0.50, 1.0);
uniform vec3 dark_color : source_color = vec3(0.09, 0.07, 0.07);

void fragment() {
	vec2 from = UV - 0.5;
	float far = length(from) * 2.0;
	vec2 at = mat2(vec2(cos(own), sin(own)), vec2(-sin(own), cos(own))) * from + 0.5;
	vec3 seen = texture(picture, at).rgb;
	float open = 1.0 - smoothstep(0.0, 0.25, far - age * 14.0);  // it runs out in a few frames
	float warm = exp(-age * 3.2) * (1.0 - smoothstep(0.35, 1.0, far) * 0.6);
	float gone = smoothstep(seconds * 0.55, seconds * 0.95, age);
	vec3 burning = mix(glow_color, hot_color, seen.g) * glow;
	ALBEDO = mix(dark_color, burning, clamp(warm * 1.3, 0.0, 1.0));
	ALPHA = smoothstep(0.25, 0.7, seen.r) * open * (1.0 - gone) * (1.0 - smoothstep(0.75, 0.98, far)) * step(0.0, age) * 0.92;
}
