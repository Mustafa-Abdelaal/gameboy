shader_type spatial;
// The blue burst itself, drawn over the whole picture just behind Archer: a bright tufted rim on the edge of the dome and
// a thin smoky veil streaked outwards inside it.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://game/battle/stage_sets/archer_blade_works_common.gdshaderinc"

uniform vec3 rim : source_color = vec3(0.1, 0.55, 1.0);
uniform vec3 rim_hot : source_color = vec3(0.6, 0.95, 1.0);
uniform vec3 veil : source_color = vec3(0.04, 0.2, 0.75);
uniform float rim_strength = 1.8;
uniform float veil_strength = 1.3;
uniform float behind_metres = 1.0;

varying vec2 ndc;

void vertex() {
	ndc = VERTEX.xy * 2.0;
	vec3 middle = (VIEW_MATRIX * vec4(burst_at, 1.0)).xyz;
	vec4 clip = PROJECTION_MATRIX * vec4(0.0, 0.0, min(middle.z - behind_metres, -0.5), 1.0);
	POSITION = vec4(ndc, clip.z / clip.w, 1.0);
}

void fragment() {
	float share = opened / DOME_FULL;
	if (opened <= 0.0 || share >= 1.0) {
		discard;
	}
	vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 0.5, 1.0);
	vec2 way = from_burst(view.xyz / view.w, VIEW_MATRIX, PROJECTION_MATRIX);
	float radius = dome_radius(opened);
	float far = length(way);
	vec2 spoke = way / max(far, 0.001);
	float tuft = cloud_at(spoke * 0.9 + vec2(TIME * 0.11, -TIME * 0.07));
	float rays = cloud_at(spoke * 1.7 + vec2(far / max(radius, 0.1) * 0.09 - TIME * 0.2, 0.3));
	float x = far / (radius * (0.88 + tuft * 0.26));
	// Torn into tufts, with a thin smoke between them.
	float edge = exp(-pow((x - 1.0) / 0.13, 2.0)) * (0.2 + 0.8 * smoothstep(0.3, 0.65, tuft));
	float hot = exp(-pow((x - 0.98) / 0.05, 2.0)) * smoothstep(0.52, 0.72, tuft);
	float inside = smoothstep(0.25, 0.95, x) * (1.0 - smoothstep(0.98, 1.15, x)) * smoothstep(0.38, 0.7, rays);
	vec3 color = rim * edge * (0.35 + smoothstep(0.35, 0.7, rays)) * rim_strength + rim_hot * hot * rim_strength
			+ veil * inside * veil_strength + veil * (1.0 - smoothstep(0.0, 1.0, x)) * 0.25;
	color *= 1.0 - smoothstep(0.1, 0.6, -way.y / max(radius, 0.1));  // it is a dome on the ground
	ALBEDO = color * (1.0 - smoothstep(0.55, 1.0, share));
}
