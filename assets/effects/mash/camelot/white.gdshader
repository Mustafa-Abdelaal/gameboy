shader_type spatial;
// The soft white that ends Lord Camelot: a sheet over the whole picture, `share` 0 = nothing, 1 = only white.
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float share = 0.0;
uniform vec4 colour : source_color = vec4(1.0);

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	ALBEDO = colour.rgb * 6.0;  // so that the game's tone mapping lands on white, not on grey
	ALPHA = share * share;
}
