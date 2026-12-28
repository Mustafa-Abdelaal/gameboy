shader_type spatial;
// The light of the last shot, drawn right over the arena and under every other effect. White light still lies on the
// ground from the slash; he stands black in front of it; he gets his colours back while the cane swings and draws a thin
// red arc; then the arena goes black for three pictures, until the blow (welt_blast_plate) takes over the whole picture.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

#include "welt_plate.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_picture : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec4 red : source_color = vec4(1.0, 0.03, 0.22, 1.0);
uniform vec2 source_at = vec2(0.66, 0.3);
uniform float light_at = 1.08; // seconds after the plate began that his colours start to come back, and how long it takes
uniform float light_for = 0.32;
uniform float arc_at = 1.0; // the red arc of the swing
uniform float hush_at = 1.76; // the arena goes black
uniform float near_metres = 1.35; // what stands nearer than this is him; the camera backs away from him
uniform float near_per_second = 1.05;

// 1 = this place of the picture shows him, 0 = arena, enemy or ground.
float him(vec2 uv, mat4 from_screen, mat4 to_world, float limit) {
	vec4 v = from_screen * vec4(uv * 2.0 - 1.0, texture(depth_picture, uv).r, 1.0);
	v.xyz /= v.w;
	float up = (to_world * vec4(v.xyz, 1.0)).y;
	return step(-v.z, limit) * step(0.06, up);
}

// A tapered upright curve: x of its middle at the height y (0..1), leaning like a bow.
float arc(vec2 uv, float x, float bow, float from, float to, float w) {
	float s = clamp((uv.y - from) / (to - from), 0.0, 1.0);
	float d = abs(uv.x - x + bow * sin(s * PI));
	float wide = w * sin(s * PI);
	return smoothstep(wide, wide * 0.4, d) * step(from, uv.y) * step(uv.y, to);
}

void fragment() {
	float aspect = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	float limit = near_metres + near_per_second * age;
	float me = him(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, limit);
	float hush = smoothstep(hush_at, hush_at + 0.05, age);
	vec3 seen = texture(screen, SCREEN_UV).rgb;
	vec2 p = vec2((SCREEN_UV.x - 0.5) * aspect, SCREEN_UV.y - 0.5);
	float r = length(p - place(source_at.x, source_at.y, aspect));

	// The arena: overlit at first, black before the blow except a glow where the enemy stands.
	float after = exp(-age / 0.22);
	vec3 arena = seen * (1.0 + 1.6 * after) + vec3(1.0, 0.9, 0.95) * 0.22 * after;
	arena = mix(arena, seen * 0.012 + seen * vec3(1.0, 0.7, 0.9) * 0.5 * exp(-pow(r / 0.16, 2.0)), hush);

	// The arc of the swing, behind him: a broad stroke for two pictures, then a thin line that fades.
	float s = age - arc_at;
	if (s > 0.0 && s < 0.42) {
		float wide = 0.0022 + 0.0095 * exp(-pow(s / 0.07, 2.0));
		float first = arc(SCREEN_UV, 0.1 - 0.05 * smoothstep(0.0, 0.3, s), 0.055, -0.02, 1.02, wide);
		float second = arc(SCREEN_UV, 0.545, -0.03, 0.08, 0.62, 0.0022) * smoothstep(0.08, 0.12, s);
		float fade = smoothstep(0.42, 0.12, s);
		arena = mix(arena, red.rgb * 1.7 + vec3(0.3, 0.1, 0.2) * exp(-s / 0.05), clamp(first + second, 0.0, 1.0) * fade);
		arena += red.rgb * 0.35 * exp(-abs(SCREEN_UV.x - 0.05) / 0.025) * fade * exp(-s / 0.1);
	}

	// Him: black against it. In the dark before the blow he is only just there.
	float dark = 1.0 - smoothstep(light_at, light_at + light_for, age);
	vec3 body = seen * mix(vec3(1.0), vec3(0.05, 0.026, 0.045), dark);
	body = mix(body, seen * 0.16, hush);
	ALBEDO = mix(arena, body, me);
	ALPHA = 1.0;
}
