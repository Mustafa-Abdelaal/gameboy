shader_type canvas_item;
// The wipe of an ultimate's takeover: a slanted band with two bright edges crossing the screen from left
// to right as `progress` goes 0 to 1.

uniform vec4 band_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 edge_color : source_color = vec4(1.0);
uniform float width = 0.9;
uniform float edge_width = 0.02;
uniform float slant = 0.3;
uniform float progress = 0.0;

void fragment() {
	float x = UV.x + (UV.y - 0.5) * slant;
	float lead = mix(-abs(slant) * 0.5, 1.0 + width + abs(slant) * 0.5, progress);
	float behind = lead - x;  // distance behind the leading edge
	float inside = step(0.0, behind) * step(behind, width);
	float edge = max(step(behind, edge_width), step(width - edge_width, behind));
	vec4 c = mix(band_color, edge_color, edge);
	COLOR = vec4(c.rgb, c.a * inside);
}
