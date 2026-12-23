shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// The glowing rim of paper_prop.gdshader: the mesh grown by `width` (share of the thing's size) and seen from
// behind. `glow` above 1 makes the bloom pick it up.

uniform vec3 edge_color : source_color = vec3(1.0, 0.76, 0.28);
uniform float glow = 2.2;
uniform float width = 0.035;
instance uniform float fade = 0.0;

void vertex() {
	VERTEX += NORMAL * width;
}

void fragment() {
	// The same pattern as paper_prop.gdshader, so the rim never shows through the paper.
	const float PATTERN[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	ivec2 cell = ivec2(FRAGCOORD.xy) % 4;
	if ((PATTERN[cell.y * 4 + cell.x] + 0.5) / 16.0 < fade) {
		discard;
	}
	ALBEDO = edge_color * glow;
}
