shader_type spatial;
// The torn, see-through flames round an arm or beside the waist: a flat sheet along +Y that turns its width to the camera.
// COLOR.r = across, COLOR.g = along, COLOR.b = half of its width (8 metres = 1), UV.x = its own number.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled, blend_mix;
#include "susanoo_common.gdshaderinc"

// 0 none, 1 the big flames of the hand signs.
instance uniform float flames : hint_range(0.0, 1.0) = 1.0;
uniform vec3 mid_color = vec3(0.105, 0.055, 1.15);
uniform vec3 deep_color = vec3(0.055, 0.024, 0.38);
uniform vec3 line_color = vec3(1.05, 0.80, 4.6);
uniform float solid : hint_range(0.0, 1.0) = 0.82;
uniform float pixels = 2.4;
uniform float rise = 1.1;
// drawn as if it were this much further away, so the arm it belongs to stays in front
uniform float push = 1.6;
// the hooks: how far apart along the flame (metres) and how far they are wound up (radians)
uniform float hook_room = 1.9;
uniform float hook_turn = 3.0;
// loose outlined scraps beside it: how many of the places hold one
uniform float scraps : hint_range(0.0, 1.0) = 0.42;

varying float own;
varying float birth;
varying float height;
varying vec2 at;
varying float half_wide;

void vertex() {
	own = UV.x;
	birth = UV2.y;
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	float wide = COLOR.b * 8.0 * smoothstep(0.0, 0.1, flames) * mix(0.35, 1.0, flames);
	half_wide = max(wide, 0.01);
	at = vec2((COLOR.r * 2.0 - 1.0) * wide, VERTEX.y);
	vec3 centre = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 side = cross(normalize(mat3(MODELVIEW_MATRIX) * vec3(0.0, 1.0, 0.0)), normalize(centre));
	side = side / max(length(side), 0.001) * smoothstep(0.0, 0.3, length(side));
	centre += side * at.x;
	POSITION = PROJECTION_MATRIX * vec4(centre, 1.0);
	vec4 far = PROJECTION_MATRIX * vec4(centre * (1.0 + push / length(centre)), 1.0);
	POSITION.z = far.z / far.w * POSITION.w;
}

// winds the sheet up round points that rise with the fire, now on one side and now on the other: the edges curl into hooks
vec2 hooked(vec2 q) {
	float up = q.y - TIME * rise * 0.8 + own * 3.7;
	float cell = floor(up / hook_room);
	vec2 any = vec2(hash3(vec3(cell, own * 7.0, 3.0)), hash3(vec3(cell, own * 7.0, 8.0)));
	vec2 from = vec2(q.x - (any.x > 0.5 ? 1.0 : -1.0) * half_wide * (0.42 + 0.2 * any.y), up - (cell + 0.5) * hook_room);
	float near = max(0.0, 1.0 - length(from) / (hook_room * 0.5));
	float turn = hook_turn * near * sqrt(near) * (any.x > 0.5 ? 1.0 : -1.0);
	vec2 wound = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * from;
	return q + wound - from;
}

// above 0 inside a small torn-off scrap, about 1 in its middle
float scrap(vec2 q) {
	vec2 grid = vec2(q.x + own * 5.0, q.y - TIME * rise * 0.6) / vec2(0.9, 1.3);
	vec3 spot = vec3(floor(grid), own * 11.0);
	vec3 any = vec3(hash3(spot), hash3(spot + 31.0), hash3(spot + 57.0));
	vec2 from = (fract(grid) - 0.5 - (any.xy - 0.5) * 0.3) * vec2(0.9, 1.3);
	from.x += from.y * (any.z - 0.5) * 1.2;
	float size = 0.10 + 0.16 * any.y;
	return any.x < scraps ? 1.0 - (abs(from.x) * 1.7 + abs(from.y) * 0.75 + 0.10 * noise3(vec3(q * 5.0, own))) / size : -1.0;
}

void fragment() {
	if (left_over(birth, height, vec3(at, own), going()) < 0.0 || flames <= 0.001) {
		discard;
	}
	float s = COLOR.g;
	float off = abs(COLOR.r * 2.0 - 1.0);
	vec2 q = hooked(at);
	float middle = abs(q.x) / half_wide;
	vec3 p = vec3(q.x * 1.30, (q.y - abs(q.x) * 0.5) * 0.50 - TIME * rise, own * 37.0 + TIME * 0.15);
	float ragged = noise3(p) * 0.40 + noise3(p * vec3(2.3, 2.1, 1.0) + 5.0) * 0.34 + noise3(p * vec3(4.9, 4.3, 1.0)) * 0.26;
	float shape = smoothstep(0.0, 0.40, s) * (1.0 - smoothstep(0.55, 1.0, s));
	// the noise loses its say towards the sheet's own edges, so those never show
	float room = (1.0 - off * off) * smoothstep(0.0, 0.12, s) * (1.0 - smoothstep(0.85, 1.0, s));
	float field = shape * 0.70 - middle * 1.05 + (ragged - 0.50) * 2.2 * room - (1.0 - flames) * 0.12;
	field = max(field, scrap(at) * 0.3 * step(0.0, 0.93 - off) * step(0.3, s) * step(s, 0.95) * smoothstep(0.0, 0.3, flames));
	if (field <= 0.0) {
		discard;
	}
	float line = 1.0 - smoothstep(0.55, 1.0, field / max(fwidth(field) * pixels, 1e-5));
	vec3 color = mix(deep_color, mid_color, smoothstep(0.32, 0.60, cloud(p * 0.8 + 9.0)));
	ALBEDO = mix(color, line_color, line);
	ALPHA = mix(solid, 0.9, line) * above_ground(height + 1.2);
}
