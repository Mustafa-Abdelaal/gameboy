shader_type spatial;
// The dark violet night Star Rail puts behind Archer as he starts his ultimate: covers everything further back than him.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 top : source_color = vec3(0.05, 0.045, 0.13);
uniform vec3 low : source_color = vec3(0.03, 0.06, 0.24);
uniform float cover = 0.86;
uniform float behind_metres = 0.7;

void vertex() {
	vec4 middle = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	vec4 clip = PROJECTION_MATRIX * vec4(0.0, 0.0, min(middle.z - behind_metres, -0.3), 1.0);
	POSITION = vec4(VERTEX.xy * 2.0, clip.z / clip.w, 1.0);
}

void fragment() {
	ALBEDO = mix(low, top, smoothstep(0.1, 0.7, 1.0 - SCREEN_UV.y));
	ALPHA = cover;
}
