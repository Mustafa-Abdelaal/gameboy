shader_type spatial;
// The torn, see-through flames round an arm or beside the waist: a flat sheet along +Y that turns its width to the camera.
// COLOR.r = across, COLOR.g = along, COLOR.b = half of its width (8 metres = 1), UV.x = its own number.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled, blend_mix;
#include "susanoo_common.gdshaderinc"

// 0 none, 1 the big flames of the hand signs.
instance uniform float flames : hint_range(0.0, 1.0) = 1.0;
uniform vec3 mid_color = vec3(0.066, 0.020, 0.80);
uniform vec3 deep_color = vec3(0.045, 0.016, 0.32);
uniform vec3 line_color = vec3(0.12, 0.05, 3.6);
uniform float solid : hint_range(0.0, 1.0) = 0.58;
uniform float pixels = 1.7;
uniform float rise = 1.1;
// drawn as if it were this much further away, so the arm it belongs to stays in front
uniform float push = 1.6;

varying float own;
varying float birth;
varying float height;
varying vec2 at;

void vertex() {
	own = UV.x;
	birth = UV2.y;
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	float wide = COLOR.b * 8.0 * smoothstep(0.0, 0.1, flames) * mix(0.5, 1.0, flames);
	at = vec2((COLOR.r * 2.0 - 1.0) * wide, VERTEX.y);
	vec3 centre = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 side = cross(normalize(mat3(MODELVIEW_MATRIX) * vec3(0.0, 1.0, 0.0)), normalize(centre));
	side = side / max(length(side), 0.001) * smoothstep(0.0, 0.3, length(side));
	centre += side * at.x;
	POSITION = PROJECTION_MATRIX * vec4(centre, 1.0);
	vec4 far = PROJECTION_MATRIX * vec4(centre * (1.0 + push / length(centre)), 1.0);
	POSITION.z = far.z / far.w * POSITION.w;
}

void fragment() {
	if (left_over(birth, height, vec3(at, own), going()) < 0.0 || flames <= 0.001) {
		discard;
	}
	float s = COLOR.g;
	float off = abs(COLOR.r * 2.0 - 1.0);
	vec3 p = vec3(at.x * 0.85, at.y * 0.55 - TIME * rise, own * 37.0);
	float ragged = noise3(p) * 0.58 + noise3(p * vec3(2.3, 2.1, 1.0) + 5.0) * 0.30 + noise3(p * vec3(4.7, 4.1, 1.0)) * 0.12;
	float shape = smoothstep(0.0, 0.22, s) * (1.0 - 0.95 * smoothstep(0.55, 1.0, s));
	float field = shape * 0.98 - off * 0.80 + (ragged - 0.62) * 1.25;
	field = min(field, (1.0 - off) * 0.6);
	if (field < 0.0) {
		discard;
	}
	float line = 1.0 - smoothstep(0.55, 1.0, field / max(fwidth(field) * pixels, 1e-5));
	vec3 color = mix(deep_color, mid_color, smoothstep(0.32, 0.60, cloud(p * 0.8 + 9.0)));
	ALBEDO = mix(color, line_color, line);
	ALPHA = mix(solid, 0.9, line) * above_ground(height + 1.2);
}
