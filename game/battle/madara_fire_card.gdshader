shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// A single flame that faces the camera (a fire left burning, a lick torn off the wall) or a puff of smoke.
#include "res://game/battle/madara_fire_common.gdshaderinc"

uniform sampler2D puff : filter_linear_mipmap, repeat_disable;
uniform bool is_smoke = false;
uniform float seed = 0.0;
uniform float erode = 0.0;
uniform vec3 colour_smoke : source_color;
uniform vec3 colour_smoke_shade : source_color;

void vertex() {
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	mat4 face = mat4(vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)) * scale.x, 0.0),
			vec4(0.0, scale.y, 0.0, 0.0), vec4(normalize(INV_VIEW_MATRIX[2].xyz), 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * face;
}

void fragment() {
	vec2 at = vec2(UV.x, 1.0 - UV.y);
	vec4 n = texture(licks, at * 0.6 + vec2(seed, -time_s * 0.35));
	if (is_smoke) {
		vec4 p = texture(puff, UV + (n.ba - 0.5) * 0.09);
		if (p.r - erode * (0.35 + n.b * 0.7) < 0.5) {
			discard;
		}
		ALBEDO = mix(colour_smoke_shade, colour_smoke, band(0.7, p.g + (n.a - 0.5) * 0.3));
		// The fire below lights its underside.
		ALBEDO = mix(ALBEDO, colour_deep, smoothstep(0.55, 1.0, UV.y + (n.b - 0.5) * 0.3) * 0.7);
	} else {
		vec2 q = vec2(at.x * 0.55 + seed + (n.b - 0.5) * 0.25, -at.y * 0.55 + time_s * 1.1);
		float tongue = texture(licks, q).r;
		float small = texture(licks, q * 2.2).g;
		float x = (at.x - 0.5) * 2.0 + (n.a - 0.5) * 0.7 * at.y;
		float body = 1.0 - abs(x) / max(1.0 - at.y * 0.85, 0.1) - at.y * 0.35 + (tongue - 0.45) * 1.0 + (small - 0.3) * 0.35;
		body -= erode * 1.3;
		if (body < 0.18) {
			discard;
		}
		float heat = body * 0.55 + tongue * 0.55 + (0.5 - at.y) * 0.3 - erode * 0.3;
		ALBEDO = mix(colour_edge, fire_colour(heat), band(0.26, body));
	}
}
