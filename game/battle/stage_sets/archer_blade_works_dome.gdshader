shader_type spatial;
// The blue burst itself, drawn over the whole picture just behind Archer: a soft rim with a few bright tufts on the edge of
// the dome and thin smoke inside it.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://game/battle/stage_sets/archer_blade_works_common.gdshaderinc"

uniform vec3 rim : source_color = vec3(0.1, 0.55, 1.0);
uniform vec3 rim_hot : source_color = vec3(0.6, 0.95, 1.0);
uniform vec3 veil : source_color = vec3(0.12, 0.16, 0.72);
uniform float rim_strength = 0.9;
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
	// Soft light on the rim, brightest in a few large tufts, and smoke that rises from him inside it.
	float x = far / (radius * (0.94 + 0.12 * cloud_at(spoke * 0.5 + vec2(TIME * 0.05, 0.0))));
	float tuft = cloud_at(way / radius * 0.3 + vec2(TIME * 0.06, 0.45));
	float edge = exp(-pow((x - 1.0) / 0.075, 2.0)) * (0.3 + 0.7 * smoothstep(0.25, 0.65, tuft));
	float hot = exp(-pow((x - 0.99) / 0.035, 2.0)) * smoothstep(0.5, 0.75, tuft);
	float curl = cloud_at(way / radius * 0.45 + vec2(0.2, TIME * 0.12));
	float smoke = (1.0 - smoothstep(0.0, 0.1, abs(curl - 0.5))) * smoothstep(0.15, 0.4, x) * (1.0 - smoothstep(0.85, 1.0, x));
	float inside = 1.0 - smoothstep(0.9, 1.05, x);
	vec3 color = rim * edge * rim_strength + rim_hot * hot * rim_strength * 0.8
			+ veil * (smoke * 0.45 + inside * 0.16) * veil_strength;
	color *= 1.0 - smoothstep(0.1, 0.6, -way.y / max(radius, 0.1));  // it is a dome on the ground
	ALBEDO = color * (1.0 - smoothstep(0.6, 0.95, share));
}
