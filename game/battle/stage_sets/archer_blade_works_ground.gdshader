shader_type spatial;
// The ground of Archer's sword wasteland: nearly black blue, brown haze seen from above, blue light round Archer.
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
#include "res://game/battle/stage_sets/archer_blade_works_common.gdshaderinc"

uniform vec3 earth : source_color = vec3(0.035, 0.035, 0.06);
uniform vec3 earth_patch : source_color = vec3(0.07, 0.065, 0.1);
uniform vec3 above_haze : source_color = vec3(0.3, 0.17, 0.12);
uniform vec3 far_haze : source_color = vec3(0.14, 0.09, 0.1);
uniform vec3 archer_light : source_color = vec3(0.05, 0.3, 0.9);
uniform float light_metres = 3.2;
uniform float light_strength = 0.5;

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
	float down = smoothstep(0.35, 0.85, normalize(CAMERA_POSITION_WORLD - world).y);
	float far = length(at.xz);
	vec2 spoke = at.xz / max(far, 0.001);
	float rays = cloud_at(spoke * 0.8 + far * 0.006);
	float haze = smoothstep(0.35, 0.75, rays * 0.55 + cloud_at(at.xz * 0.04 + TIME * 0.004) * 0.45);
	color = mix(color, above_haze, down * (0.25 + 0.75 * haze));
	color = mix(color, far_haze, smoothstep(20.0, 80.0, length(VERTEX)) * (1.0 - down * 0.5));
	float from_him = length(world.xz - burst_at.xz);
	float pool = exp(-from_him * from_him / (light_metres * light_metres));
	float light = outside_dome(VERTEX, VIEW_MATRIX, PROJECTION_MATRIX) ? outside_light : 1.0;
	ALBEDO = color * light + archer_light * pool * light_strength * (0.5 + smoothstep(0.4, 0.75, fine));
}
