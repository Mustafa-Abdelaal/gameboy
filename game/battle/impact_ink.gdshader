shader_type spatial;
// Impact frame (B25), the fighters: the overlay on every fighter mesh while the frame shows. It paints
// the body flat ink and writes 1 into the stencil buffer, and impact_paper.gdshader then skips those
// pixels. Writing ALPHA keeps it in the transparent pass, where its render_priority puts it after every
// hit effect, so no glow tints the silhouettes.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;
stencil_mode write, compare_always, 1;

uniform vec4 ink : source_color = vec4(0.0, 0.0, 0.0, 1.0);

void fragment() {
	ALBEDO = ink.rgb;
	ALPHA = ink.a;
}
