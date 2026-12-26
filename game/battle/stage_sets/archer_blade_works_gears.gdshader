shader_type spatial;
// The huge gears in Archer's storm sky: dim, low in contrast, half lost in the clouds. INSTANCE_CUSTOM: turns a minute,
// how much of it is lost (0 to 1).
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
#include "res://game/battle/stage_sets/archer_blade_works_common.gdshaderinc"

uniform sampler2D face : source_color, filter_linear_mipmap, repeat_enable;  // the gear picture of the Star Rail ultimate
uniform vec3 iron : source_color = vec3(0.14, 0.075, 0.06);
uniform float least_lost = 0.32;

varying vec3 at;
varying vec2 on_gear;
varying float lost;
varying vec3 side;

void vertex() {
	float turn = TIME * INSTANCE_CUSTOM.x * TAU / 60.0;
	mat2 by = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	on_gear = VERTEX.xy;
	VERTEX.xy = by * VERTEX.xy;
	NORMAL.xy = by * NORMAL.xy;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD;
	side = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	lost = INSTANCE_CUSTOM.y;
}

void fragment() {
	if (outside_dome(VERTEX, VIEW_MATRIX, PROJECTION_MATRIX)) {
		discard;
	}
	vec3 way = normalize(at);
	vec3 sky = storm_sky(way, TIME);
	float paint = texture(face, on_gear * 0.46 + 0.5).r;
	float lit = clamp(dot(side, normalize(glow_way)), 0.0, 1.0);
	vec3 color = iron * (0.5 + paint * 2.5) + cloud_lit * lit * 0.04;
	float veil = smoothstep(0.4, 0.75, cloud_at(way.xy * 0.9 + way.z * 0.4 + TIME * cloud_drift));
	float low = 1.0 - smoothstep(-0.05, 0.25, way.y);
	ALBEDO = mix(color, sky, clamp(least_lost + lost * 0.25 + veil * 0.45 + low * low * 0.25, 0.0, 0.93));
}
