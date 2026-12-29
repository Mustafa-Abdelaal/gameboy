shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, alpha_to_coverage;
// A single flame that faces the camera: a fire left burning on the floor. A small piece of the same drawing as the wall.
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
	// The flame stands 1 high on a card of 1 by 1; drawn as fire of 1.5 m that bursts from 2 m below, so it points up.
	vec2 m = vec2((UV.x - 0.5) * 4.0, (1.0 - UV.y) * 4.0);
	vec4 c = fire(m, 2.0, vec2(0.95, 1.5) * (1.0 - erode * 0.6), seed, 0.0, 0.5, erode);
	// A rounded foot instead of the card's straight one.
	c.a = min(c.a, 0.5 + (m.y - 0.4 * m.x * m.x) * 2.0);
	// Nor a straight side or top where a lobe is wider than the card.
	c.a = min(c.a, 0.5 + (1.0 - length(vec2(m.x / 1.95, m.y / 3.9))) * 6.0);
	ALBEDO = c.rgb;
	// Smooth edges: the slope in `a` becomes coverage of the screen's extra samples, still without any see-through layer.
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.3;
	ALPHA_ANTIALIASING_EDGE = 0.2;
	ALPHA_TEXTURE_COORDINATE = UV;
}
