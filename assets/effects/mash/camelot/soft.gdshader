shader_type spatial;
// A soft round light that always looks at the camera: glow, spark or dust. Its edge is fully clear, so the square it is drawn on never shows.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 colour : source_color = vec4(1.0);
uniform float strength = 1.0;
uniform float power = 2.0;  // higher = smaller bright middle

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	float tall = length(MODEL_MATRIX[1].xyz);  // another height = a streak
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * tall, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}

void fragment() {
	float near = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	float light = pow(near, power);
	ALBEDO = (colour.rgb * COLOR.rgb + vec3(light * light * 0.6)) * light * strength * COLOR.a;
}
