shader_type spatial;
render_mode unshaded, fog_disabled, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// One ball of dust on a square that always faces the camera, drawn as in the anime: flat greys, a torn edge, dark crumbs.
// `seed` gives every ball its own shape. The soft one for other uses: assets/props/madara/meteor_dust.gdshader.

#include "drawn.gdshaderinc"

uniform vec4 light_tone : source_color = vec4(0.62, 0.62, 0.61, 1.0);
uniform vec4 mid_tone : source_color = vec4(0.50, 0.50, 0.50, 1.0);
uniform vec4 shade_tone : source_color = vec4(0.40, 0.40, 0.41, 1.0);
uniform vec4 crumb_tone : source_color = vec4(0.17, 0.17, 0.18, 1.0);
uniform float pictures = 12.0;       // redrawn this often a second, like the anime
instance uniform float seed = 0.0;

varying float over_floor;
varying float ball_size;
varying float ahead;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 middle = MODEL_MATRIX[3].xyz;
	vec3 here = middle + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	ball_size = max(size, 0.01);
	ahead = -(VIEW_MATRIX * vec4(middle, 1.0)).z;
	over_floor = here.y / max(size * 0.12, 0.01);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(here, 1.0);
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	at.y = -at.y;
	float own = floor(seed * 971.0);
	float t = floor(TIME * pictures) / pictures;
	float a = atan(at.y, at.x);
	float r = length(at);
	vec2 roll = vec2(own, own * 0.37 - t * 0.5);
	// the lobes: a few big ones, small points on them
	float lobes = d_noise(vec2(cos(a), sin(a)) * 1.7 + roll);
	float edge = 0.52 + 0.30 * lobes + 0.13 * d_points(a * 2.55 + own, own) + 0.05 * d_points(a * 7.96 + own, own + 2.0)
			+ (d_noise(at * 15.0 + own) - 0.5) * 0.05;
	float soft = max(fwidth(r) * 1.4, 0.003);
	float lit = at.y * 1.05 - at.x * 0.55 + (d_noise(at * 3.4 + roll) - 0.5) * 0.95 + (d_noise(at * 9.0 + roll) - 0.5) * 0.55;
	float w = max(fwidth(lit), 0.004);
	vec3 tone = mix(shade_tone.rgb, mid_tone.rgb, smoothstep(-0.12 - w, -0.12 + w, lit));
	tone = mix(tone, light_tone.rgb, smoothstep(0.26 - w, 0.26 + w, lit));
	tone = mix(tone, crumb_tone.rgb, d_crumbs(at * 4.5 + own, 0.16));
	ALBEDO = tone;
	// a ball that the camera flies into melts away instead of popping
	float near = smoothstep(0.15, 0.5, ahead / ball_size);
	ALPHA = clamp((1.0 - smoothstep(edge - soft, edge + soft, r)) * smoothstep(-0.1, 0.4, over_floor) * near, 0.0, 1.0);
}
