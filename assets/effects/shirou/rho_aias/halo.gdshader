shader_type spatial;
// The soft glow round the whole flower, behind it. Weak in the middle of the petals so the gaps stay dark.
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

uniform vec3 colour : source_color;
uniform float strength;
// set by rho_aias.gd
uniform float unwind;
uniform float broken;

void vertex() {
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX[0] *= scale.x;
	MODELVIEW_MATRIX[1] *= scale.y;
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float glow = exp(-pow((r - 0.55) / 0.22, 2.0)) * (1.0 - smoothstep(0.85, 1.0, r));
	ALBEDO = colour;
	ALPHA = glow * strength * unwind * (1.0 - broken);
}
