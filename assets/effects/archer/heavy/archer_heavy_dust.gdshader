shader_type spatial;
// Dust rolling out along the ground from a blow, with embers in it. One MultiMesh: every piece works out its own way from
// its number, so a slow picture never loses one. `ember` pieces glow and rise, the others are soft puffs.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "archer_heavy_shared.gdshaderinc"

uniform sampler2D depth_picture : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec4 dust : source_color = vec4(0.42, 0.3, 0.26, 1.0);
uniform vec4 lit : source_color = vec4(1.0, 0.45, 0.16, 1.0);
uniform float ember = 0.0;
uniform float reach = 8.0; // metres the wave runs
uniform float seconds = 1.7;
uniform float strength = 0.6;

varying float life;
varying float mark;

void vertex() {
	float n = float(INSTANCE_ID);
	float a = hash2(vec2(n, 1.3)) * TAU;
	float quick = hash2(vec2(n, 7.7));
	mark = hash2(vec2(n, 3.1));
	life = clamp((age - mark * 0.12 * (1.0 + ember * 3.0)) / (seconds * (0.6 + 0.4 * quick)), 0.0, 1.0);
	float gone = 1.0 - pow(1.0 - life, 3.2);
	vec3 at = vec3(cos(a), 0.0, sin(a)) * gone * reach * (0.35 + 0.65 * quick);
	at.y = mix(0.25 + 0.9 * life * mark, 0.3 + 4.6 * gone * mark + 0.4 * sin(age * 7.0 + n), ember);
	float size = mix(0.8 + 2.3 * gone, 0.035 + 0.05 * quick, ember);
	size *= step(0.0001, life);
	vec3 centre = (VIEW_MATRIX * MODEL_MATRIX * vec4(at, 1.0)).xyz;
	float s = n * 2.4 + age * (quick - 0.5);
	vec2 corner = mat2(vec2(cos(s), sin(s)), vec2(-sin(s), cos(s))) * VERTEX.xy * vec2(1.0, mix(0.75, 2.2, ember));
	POSITION = PROJECTION_MATRIX * vec4(centre + vec3(corner * size, 0.0), 1.0);
	VERTEX = centre + vec3(corner * size, 0.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float cloud = smoothstep(1.0, 0.1, r + 0.7 * (fbm(UV * 3.4 + mark * 40.0) - 0.4));
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_picture, SCREEN_UV).r, 1.0);
	float soft = clamp((-behind.z / behind.w + VERTEX.z) / 0.6, 0.0, 1.0);
	float glow = exp(-life * 4.5);
	float puff = cloud * soft * strength * smoothstep(0.0, 0.08, life) * pow(1.0 - life, 1.4);
	float dot_ = smoothstep(1.0, 0.3, r) * (1.0 - life) * (0.6 + 0.4 * sin(age * 40.0 + mark * 90.0));
	ALBEDO = mix(mix(dust.rgb * 0.5, lit.rgb * 1.7, glow * (1.0 - UV.y * 0.6)), lit.rgb * 3.4, ember);
	ALPHA = mix(puff, dot_, ember);
}
