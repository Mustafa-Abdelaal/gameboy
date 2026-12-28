shader_type spatial;
// The light of the last shot, drawn right over the arena and under every other effect. He stands dark against the
// arena with a red edge, as long as the red line burns behind him; the colours come back before he snaps his cane; the
// arena goes dark for three pictures, then the blow throws magenta light on the ground, the enemy and his edge.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

#include "welt_plate.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_picture : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec4 red : source_color = vec4(1.0, 0.06, 0.2, 1.0);
uniform vec4 magenta : source_color = vec4(1.0, 0.1, 0.72, 1.0);
uniform vec2 source_at = vec2(0.51, 0.34);
uniform float blow_at = 2.03; // seconds after the plate began
uniform float near_metres = 1.35; // what stands nearer than this is him; the camera backs away from him
uniform float near_per_second = 1.05;

// 1 = this place of the picture shows him, 0 = arena, enemy or ground.
float him(vec2 uv, mat4 from_screen, mat4 to_world, float limit) {
	vec4 v = from_screen * vec4(uv * 2.0 - 1.0, texture(depth_picture, uv).r, 1.0);
	v.xyz /= v.w;
	float up = (to_world * vec4(v.xyz, 1.0)).y;
	return step(-v.z, limit) * step(0.06, up);
}

void fragment() {
	float aspect = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	float limit = near_metres + near_per_second * age;
	float me = him(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, limit);
	float t = age - blow_at;
	float blow = step(0.0, t) * exp(-max(t, 0.0) / 0.3);
	float hush = smoothstep(-0.09, -0.06, t) * step(t, 0.0);
	vec3 seen = texture(screen, SCREEN_UV).rgb;

	// Ground, ruins, enemy: magenta light from the enemy's place, strongest near it.
	vec2 p = vec2((SCREEN_UV.x - 0.5) * aspect, SCREEN_UV.y - 0.5);
	float r = length(p - place(source_at.x, source_at.y, aspect));
	vec3 arena = seen * mix(vec3(1.0), vec3(3.4, 0.5, 2.7) * (0.45 + 1.5 * exp(-r / 0.4)), blow);
	arena += magenta.rgb * 0.16 * blow * exp(-r / 0.5);
	arena *= 1.0 - 0.93 * hush;

	// Him: dark, with the light behind him on his edge.
	float dark = smoothstep(1.78, 1.38, age);
	dark = max(dark, max(hush * 0.85, step(0.0, t) * smoothstep(0.42, 0.12, t) * 0.92));
	float edge = 0.0;
	for (int i = 1; i <= 3; i++) {
		vec2 step_ = vec2(0.0016 / aspect * 1.4, -0.0016) * float(i);
		edge += 1.0 - him(SCREEN_UV + step_, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, limit + 0.6);
	}
	edge /= 3.0;
	vec3 body = seen * mix(vec3(1.0), vec3(0.055, 0.035, 0.05), dark);
	body += edge * (red.rgb * 0.9 * smoothstep(1.9, 1.4, age) + magenta.rgb * 2.6 * blow);
	ALBEDO = mix(arena, body, me);
	ALPHA = 1.0;
}
