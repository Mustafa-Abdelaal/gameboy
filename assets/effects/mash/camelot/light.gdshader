shader_type spatial;
// Light drawn as shapes: the round circle, the blaze at its foot, the glow at the far end. COLOR.a is how strong a stroke is.
// It adds light AND covers a little of what is behind it, so the cyan stays cyan in front of a bright sky.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float strength = 1.0;  // turn down to 0 to fade it out
uniform float boost = 1.6;     // extra light for the strongest strokes, so that they glow
uniform float cover = 0.92;    // how much a full stroke hides what is behind it

varying vec4 paint;

void vertex() {
	paint = vec4(pow(COLOR.rgb, vec3(2.2)), COLOR.a);
}

void fragment() {
	float a = clamp(paint.a, 0.0, 1.0);
	ALBEDO = max(paint.rgb, vec3(0.0)) * a * (1.0 + boost * a * a) * strength;
	ALPHA = a * cover * min(strength, 1.0);
}
