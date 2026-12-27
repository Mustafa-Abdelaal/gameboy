shader_type canvas_item;
// Lets the lower part of a picture melt away, so a hero shown from the knees up has no hard cut.

uniform float fade_from = 0.7;
uniform float fade_to = 1.0;

void fragment() {
	COLOR *= 1.0 - smoothstep(fade_from, fade_to, UV.y);
}
