shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// A single flame that faces the camera: a fire left burning on the floor.
#include "res://game/battle/madara_fire_common.gdshaderinc"

uniform float seed = 0.0;
uniform float erode = 0.0;

void vertex() {
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	mat4 face = mat4(vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)) * scale.x, 0.0),
			vec4(0.0, scale.y, 0.0, 0.0), vec4(normalize(INV_VIEW_MATRIX[2].xyz), 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * face;
}

void fragment() {
	vec2 at = vec2(UV.x, 1.0 - UV.y);
	vec4 n = texture(licks, at * 0.5 + vec2(seed, -time_s * 0.35));
	float tongue = texture(licks, vec2(at.x * 0.45 + seed + (n.b - 0.5) * 0.2, -at.y * 0.45 + time_s * 1.1)).g;
	float x = (at.x - 0.5) * 2.0 + (n.a - 0.5) * 0.7 * at.y;
	float body = 1.0 - abs(x) / max(1.0 - at.y * 0.85, 0.1) - at.y * 0.35 + (tongue - 0.45) - erode * 1.3;
	if (body < 0.18) {
		discard;
	}
	ALBEDO = fire_colour(0.34 + smoothstep(0.38, 0.46, body) * 0.27 + smoothstep(0.6, 0.9, body) * 0.25);
}
