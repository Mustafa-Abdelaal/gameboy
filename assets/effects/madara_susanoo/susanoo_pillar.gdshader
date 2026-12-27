shader_type spatial;
// A pillar of blue flame that shoots out of the ground where two blades of Madara's Susanoo land. An upright sheet that
// turns to the camera. White-cyan heart, blue body, torn deep-blue edge.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled, blend_premul_alpha;
#include "res://assets/props/madara_susanoo/susanoo_common.gdshaderinc"

instance uniform float age = -1.0;
instance uniform float own = 0.0;  // its own number, so no two look the same
uniform vec2 size = vec2(7.0, 16.0);
uniform float tall = 13.0;  // metres it shoots up
uniform float thick = 0.95;  // half of its width, metres
uniform float shoot = 13.0;  // how fast it comes up
uniform float hold = 0.40;
uniform float gone_at = 0.85;
uniform float rush = 15.0;  // metres per second the flames run upward
uniform vec3 heart_color = vec3(2.6, 4.6, 5.4);
uniform vec3 body_color = vec3(0.03, 0.62, 3.0);
uniform vec3 edge_color = vec3(0.01, 0.03, 0.75);

void vertex() {
	vec3 to_eye = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec3 ahead = normalize(vec3(to_eye.x, 0.0, to_eye.z));
	vec3 side = cross(vec3(0.0, 1.0, 0.0), ahead);
	mat4 upright = mat4(vec4(side, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(ahead, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * upright;
}

void fragment() {
	if (age < 0.0) {
		discard;
	}
	vec2 p = vec2((UV.x - 0.5) * size.x, (1.0 - UV.y) * size.y);
	float up = clamp(p.y / tall, 0.0, 1.0);
	float ending = smoothstep(hold, gone_at, age);
	vec3 q = vec3(p.x * 0.85, p.y * 0.30 - age * rush * 0.30, own * 17.0 + age * 0.8);
	float big = noise3(q);
	float small = noise3(q * vec3(2.6, 2.3, 1.0) + 5.0);
	float ragged = big * 0.6 + small * 0.4;
	float sway = (noise3(vec3(p.y * 0.22 - age * 3.0, own * 9.0, 2.0)) - 0.5) * 2.2 * up;
	float wide = thick * (1.0 + 1.5 * exp(-p.y / 0.55)) * mix(1.0, 0.42, up) * (1.0 - 0.85 * ending) * (0.55 + 0.45 * (1.0 - exp(-age * 30.0)));
	float side = 1.0 - abs(p.x + sway) / (wide * (0.55 + 1.15 * ragged));
	float top = tall * (1.0 - exp(-age * shoot));
	float tip = (top - p.y + (small - 0.5) * 3.0) / 3.0;
	float field = min(side, tip) - ending * ragged * 0.9;
	field *= smoothstep(0.5, 0.40, abs(UV.x - 0.5));
	if (field <= 0.0) {
		discard;
	}
	float body = smoothstep(0.10, 0.34, field);
	float heart = smoothstep(0.42, 0.78, field + (small - 0.5) * 0.3) * (1.0 - ending);
	vec3 color = mix(mix(edge_color, body_color, body), heart_color, heart);
	float cover = smoothstep(0.0, 0.10, field) * mix(0.92, 0.6, ending);
	ALBEDO = color * cover;
	ALPHA = cover;
}
