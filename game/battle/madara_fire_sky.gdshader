shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled, blend_mix, depth_draw_never;
// The sky while the fire burns: a ball around the fight, seen from inside, dark orange over the ground and nearly black high up, with torn clouds
// lit from below. It only covers what lies further away than the ball.
uniform sampler2D petals : filter_linear_mipmap, repeat_enable;
uniform vec3 colour_sky_low : source_color;
uniform vec3 colour_sky_high : source_color;
uniform float share = 0.0;

varying vec3 way;

void vertex() {
	way = VERTEX;
}

void fragment() {
	vec3 d = normalize(way);
	float up = clamp(d.y, 0.0, 1.0);
	vec2 at = vec2(atan(d.x, d.z) * 0.9, up * 3.0);
	float cloud = texture(petals, at * vec2(0.6, 0.55)).g * 0.6 + texture(petals, at * vec2(1.7, 1.9) + 0.37).g * 0.4;
	vec3 c = mix(colour_sky_low, colour_sky_high, smoothstep(0.0, 0.55, up));
	ALBEDO = c * mix(0.6, 1.5, smoothstep(0.35, 0.7, cloud));
	ALPHA = share;
}
