shader_type canvas_item;
// The whole picture goes dark: `share` 0 nothing, 1 black.
uniform float share = 0.0;

void fragment() {
	COLOR = vec4(0.0, 0.0, 0.0, clamp(share, 0.0, 1.0));
}
