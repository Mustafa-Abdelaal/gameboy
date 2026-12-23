shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// Folded paper in the toon look, for the things of prop cues: every flat face has one of two hard tones, by
// whether it looks toward `light_from` (as the camera sees it: x right, y up, z to the camera). Its glowing rim
// is a second pass: paper_prop_edge.gdshader. PropPlayer sets `fade` (0 there, 1 gone) on a burst or a fade.

uniform vec3 lit_color : source_color = vec3(0.86, 0.08, 0.16);
uniform vec3 shade_color : source_color = vec3(0.42, 0.02, 0.1);
uniform vec3 light_from = vec3(-0.6, 0.6, 0.5);
uniform float turn_point = 0.45;
instance uniform float fade = 0.0;

void fragment() {
	// Fading takes pixels away in an even pattern: a see-through thing would show its own back.
	const float PATTERN[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	ivec2 cell = ivec2(FRAGCOORD.xy) % 4;
	if ((PATTERN[cell.y * 4 + cell.x] + 0.5) / 16.0 < fade) {
		discard;
	}
	vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	face *= sign(face.z);
	ALBEDO = mix(shade_color, lit_color, step(turn_point, dot(face, normalize(light_from))));
}
