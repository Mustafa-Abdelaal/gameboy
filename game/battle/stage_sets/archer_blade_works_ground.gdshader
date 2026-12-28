shader_type spatial;
// The ground of Archer's sword wasteland: dark brown, brown haze seen from above, blue light round Archer while the dome opens.
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
#include "res://game/battle/stage_sets/archer_blade_works_common.gdshaderinc"

uniform vec3 earth : source_color = vec3(0.05, 0.036, 0.036);
uniform vec3 earth_patch : source_color = vec3(0.12, 0.08, 0.075);
uniform vec3 far_haze : source_color = vec3(0.14, 0.09, 0.1);
uniform vec3 archer_light : source_color = vec3(0.14, 0.36, 0.72);
uniform vec3 ochre : source_color = vec3(0.62, 0.44, 0.2);  // the glow round him seen from the sky
uniform float light_metres = 4.5;
uniform float light_strength = 0.55;

varying vec3 at;
varying vec3 world;

void vertex() {
	at = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float wide = cloud_at(at.xz * 0.025);
	float fine = cloud_at(at.xz * 0.12 + 0.4);
	vec3 color = mix(earth, earth_patch, smoothstep(0.45, 0.75, wide * 0.5 + fine * 0.5));
	// Seen from above: clouds of brown haze, drawn out from the middle.
	float down = smoothstep(0.2, 0.6, normalize(CAMERA_POSITION_WORLD - world).y);
	vec2 off = world.xz - burst_at.xz;
	color = mix(color, land_from_above(off, TIME), down * mix(0.55, 1.0, smoothstep(6.0, 32.0, length(off))));
	color = mix(color, far_haze, smoothstep(20.0, 80.0, length(VERTEX)) * (1.0 - down));
	float from_him = length(off);
	float pool = exp(-from_him * from_him / (light_metres * light_metres));
	color += ochre * exp(-from_him * from_him / 90.0) * down * (0.4 + 0.6 * fine);
	float light = outside_dome(VERTEX, VIEW_MATRIX, PROJECTION_MATRIX) ? outside_light : 1.0;
	ALBEDO = color * light + archer_light * pool * (1.0 - down) * (1.0 - smoothstep(0.7, 1.0, opened)) * light_strength * (0.5 + smoothstep(0.4, 0.75, fine));
}
