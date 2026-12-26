shader_type spatial;
// The huge gears far off in the sky of the sword wasteland, all in one draw call. INSTANCE_CUSTOM: turns a minute, how much
// of it is lost in the haze (0 to 1).
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
#include "res://game/battle/stage_sets/blade_works_common.gdshaderinc"

uniform vec3 iron : source_color = vec3(0.075, 0.06, 0.075);

varying vec3 at;
varying vec3 side;
varying float lost;

void vertex() {
	float turn = TIME * INSTANCE_CUSTOM.x * TAU / 60.0;
	mat2 by = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	VERTEX.xy = by * VERTEX.xy;
	NORMAL.xy = by * NORMAL.xy;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD;  // seen from the camera: in a many-copies mesh NODE_POSITION_WORLD is the copy's own place, not the set's
	side = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	lost = INSTANCE_CUSTOM.y;
}

void fragment() {
	if (opened < SWAP) {
		discard;
	}
	vec3 way = normalize(at);
	float lit = clamp(dot(side, normalize(SUN_WAY + vec3(0.0, 0.5, 0.0))), 0.0, 1.0);
	vec3 color = iron * (0.55 + shade_color) + sun_color * iron * lit * 1.6;
	float low = 1.0 - smoothstep(-0.05, 0.42, way.y);  // the foot of a gear stands in the haze
	ALBEDO = mix(color, sky_color(way), clamp(lost * 0.55 + low * low * 0.5 + air.w * 0.15, 0.0, 0.94));
}
