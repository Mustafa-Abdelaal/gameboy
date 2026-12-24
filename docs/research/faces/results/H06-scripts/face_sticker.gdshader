shader_type spatial;
// One flat picture out of a sheet, drawn on a thin copy of the face skin. `cell` is per character (instance uniform), so all share one material.
render_mode unshaded, cull_back, depth_draw_never;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform ivec2 grid = ivec2(4, 2);
uniform vec4 cover_color : source_color = vec4(1.0, 0.9, 0.85, 1.0); // skin patch that hides the drawn mouth line; alpha 0 = none
uniform vec2 cover_size = vec2(0.42, 0.16);                          // half size of that patch, 0..0.5 of the sticker
instance uniform float cell = -1.0;                                   // -1 = off
instance uniform float size = 1.0;
void vertex() { if (cell < 0.0) { VERTEX = vec3(0.0); } }
void fragment() {
	vec2 p = (UV2 - 0.5) / size;
	float cover = cover_color.a * (1.0 - smoothstep(0.7, 1.0, length((UV2 - 0.5) / cover_size)));
	vec4 t = vec4(0.0);
	if (max(abs(p.x), abs(p.y)) < 0.49) {
		vec2 c = vec2(mod(cell, float(grid.x)), floor(cell / float(grid.x)));
		t = textureLod(atlas, (c + p + 0.5) / vec2(grid), 0.0);
	}
	float a = t.a + cover * (1.0 - t.a);
	ALBEDO = mix(cover_color.rgb, t.rgb, t.a / max(a, 0.001));
	ALPHA = a;
}
