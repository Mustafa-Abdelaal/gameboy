shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// The dark line round a thing of a prop cue, as round the characters (toon_outline.gdshader): the mesh pushed
// out a few pixels along its smoothed normal (in TANGENT) and seen from behind. A thing can be as small as a
// palm, so the line is never wider than `most` of the thing.

#include "res://game/battle/prop_fx/prop_shape.gdshaderinc"

uniform vec3 ink = vec3(0.028, 0.006, 0.008);
uniform vec3 hot_ink = vec3(0.6, 0.1, 0.01);
uniform float pixels = 2.0;             // on a screen `screen_height` tall
uniform float screen_height = 1080.0;
uniform float most = 0.012;

void vertex() {
	vec3 along = TANGENT;
	shape(VERTEX, NORMAL, along, UV, COLOR);
	float depth = max(-(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z, 0.01);
	float metres = pixels / screen_height * 2.0 * depth / abs(PROJECTION_MATRIX[1][1]);
	float size = max(length(MODEL_MATRIX[1].xyz), 1e-4);
	VERTEX += normalize(along) * min(metres / size, most);
}

void fragment() {
	if (faded(FRAGCOORD.xy)) {
		discard;
	}
	ALBEDO = mix(ink, hot_ink, smoothstep(0.5, 1.0, heat));
}
