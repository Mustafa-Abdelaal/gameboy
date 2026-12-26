shader_type spatial;
// The swords that stand in the wasteland, all of one kind in one draw call. Each comes up out of the ground as the ring of
// fire passes it. INSTANCE_CUSTOM: metres from the middle of the set, a number of its own (0 to 1).
render_mode world_vertex_coords, specular_disabled, ambient_light_disabled, cull_back;
#include "res://game/battle/stage_sets/blade_works_common.gdshaderinc"

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform float hidden_metres = 2.2;  // how deep it waits

varying vec3 at;
varying float number;
varying float heat;
varying float reached;

void vertex() {
	float passed = ring_metres(opened) - INSTANCE_CUSTOM.x;
	reached = passed;
	float up = smoothstep(0.0, 3.0, passed);
	heat = exp(-max(passed, 0.0) * 0.35);
	number = INSTANCE_CUSTOM.y;
	VERTEX.y -= hidden_metres * (1.0 - up);
	at = VERTEX - CAMERA_POSITION_WORLD;  // seen from the camera: in a many-copies mesh NODE_POSITION_WORLD is the copy's own place, not the set's
}

void fragment() {
	if (reached < 0.0) {  // the hills are higher than the arena: without this they would stand there early
		discard;
	}
	vec3 color = texture(paint, UV).rgb * mix(0.6, 1.05, number);
	color = mix(color, vec3(dot(color, vec3(0.3, 0.6, 0.1))) * vec3(1.0, 0.86, 0.74), 0.3);  // weathered
	float metres = length(VERTEX);
	float share = smoothstep(air.x, air.y, metres) * air.z;
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	ALBEDO = color * (1.0 - share);
	EMISSION = (color * shade_color + sun_color * rim * 0.25) * (1.0 - share) + through_air(vec3(0.0), at, metres) + fire_color * heat * 0.6;
	ROUGHNESS = 1.0;
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float lit = smoothstep(0.0, 0.25, dot(NORMAL, LIGHT)) * ATTENUATION;
		float shine = smoothstep(0.9, 0.97, dot(NORMAL, normalize(LIGHT + VIEW))) * 0.8;
		DIFFUSE_LIGHT += sun_color * lit * (1.0 + shine);
	} else {
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION;
	}
}
