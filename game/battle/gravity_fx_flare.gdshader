shader_type spatial;
// One big light facing the camera, made of parts that can each be off: a white-hot disc, a soft glow round it, uneven
// rays that run to the edge, a thin ring, and a star of four points. Radii are shares of the layer's size (0.5 = a
// disc half as wide as the layer). `cover` 0 adds light, 1 paints over what is behind (so it fills the screen).
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform vec3 color_core : source_color = vec3(1.0);
uniform vec3 color_body : source_color = vec3(0.1, 0.75, 1.0);
uniform vec3 color_edge : source_color = vec3(0.0, 0.1, 0.6);
uniform float intensity = 1.5;
uniform float cover = 0.8;
uniform float disc = 0.0;
uniform float disc_soft = 0.03;
uniform float glow = 0.0;        // strength of the soft light round the disc
uniform float glow_fall = 4.0;   // how fast it falls toward the edge
uniform float rays = 0.0;        // strength
uniform float ray_count = 28.0;
uniform float ray_sharp = 3.0;   // above 1 = fewer and thinner
uniform float ray_fall = 1.2;
uniform float ray_drift = 1.0;   // how fast the rays change
uniform float ring = 0.0;        // strength
uniform float ring_at = 0.9;
uniform float ring_width = 0.01;
uniform float star = 0.0;        // strength
uniform float star_thin = 40.0;
uniform float star_fall = 3.0;
uniform float star_wide = 1.0;   // above 1 = the sideways points are longer than the upright ones
uniform float roll_degrees = 0.0;
uniform float view_push = 0.0;   // metres toward the camera, so nothing cuts it
uniform float floor_cut = -100.0; // world height below which it fades (the floor)
uniform float seed = 0.0;

varying float high;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 centre = MODEL_MATRIX[3].xyz;
	centre += normalize(CAMERA_POSITION_WORLD - centre) * view_push;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	high = (centre + (right * VERTEX.x + up * VERTEX.y) * size).y;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right * size, 0.0), vec4(up * size, 0.0), vec4(INV_VIEW_MATRIX[2].xyz * size, 0.0), vec4(centre, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float turn = radians(roll_degrees);
	p = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p;
	float r = length(p);
	float ang = atan(p.y, p.x) / TAU + 0.5;
	float out_of = max(r - disc, 0.0);
	float light = 1.0 - smoothstep(disc, disc + disc_soft, r + 0.0001);
	light *= step(0.0001, disc);
	light += glow * exp(-out_of * glow_fall);
	if (rays > 0.0) {
		float n = gfx_ring_noise(vec2(ang * ray_count, fx_age * ray_drift + seed), ray_count) * 0.6
				+ gfx_ring_noise(vec2(ang * ray_count * 3.0, fx_age * ray_drift * 2.0 + seed + 9.0), ray_count * 3.0) * 0.4;
		light += rays * pow(n, ray_sharp) * 3.0 * exp(-out_of * ray_fall);
	}
	if (ring > 0.0) {
		float d = abs(r - ring_at);
		light += ring * ((1.0 - smoothstep(ring_width * 0.5, ring_width, d)) + 0.35 * exp(-d / (ring_width * 3.0)));
	}
	if (star > 0.0) {
		vec2 q = abs(p) / vec2(star_wide, 1.0);
		float arms = exp(-q.y * star_thin * star_wide * (1.0 + q.x * 2.0)) * exp(-q.x * star_fall) + exp(-q.x * star_thin * (1.0 + q.y * 2.0)) * exp(-q.y * star_fall);
		light += star * arms * 1.4;
	}
	light *= 1.0 - smoothstep(0.86, 1.0, r);
	light *= smoothstep(floor_cut, floor_cut + 0.3, high);
	float s = clamp(light, 0.0, 1.0);
	vec3 col = mix(color_edge, color_body, smoothstep(0.03, 0.45, s));
	col = mix(col, color_core, smoothstep(0.6, 0.95, s));
	float alpha = s * fx_fade;
	ALBEDO = col * intensity * alpha;
	ALPHA = alpha * cover;
}
