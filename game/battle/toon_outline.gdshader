shader_type spatial;
// Ink outline for the toon characters (build item B17): an inverted hull, the second pass of each
// toon material (set by ToonLook). It doubles the draw calls of every outlined mesh.
// The hull is pushed out in clip space along the SMOOTHED normal, which ToonLook stores in TANGENT
// (Godot skins vertex, normal and tangent, so the hull follows the animation). The push is in screen
// pixels, scaled to the screen height and by distance, so the line looks the same at any resolution.
// Method: docs/research/results/06-toon-shader-and-hsr-look.md section 2.3 and Appendix A. Every number
// below is a fallback; the real ones come from the ToonPreset and ToonSurface through ToonLook.
render_mode unshaded, cull_front;

#include "res://game/battle/dissolve.gdshaderinc"

uniform float width_px = 2.0;               // line width in pixels on a screen reference_height tall, at ref_distance
uniform float reference_height = 1080.0;
uniform float ref_distance = 8.0;
uniform vec2 width_clamp = vec2(0.5, 1.5);
uniform float z_push = 0.0;                 // metres away from the camera, hides inner lines
uniform vec4 outline_color : source_color = vec4(0.05, 0.03, 0.05, 1.0);

void vertex() {
	v_dissolve_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 view_n = normalize((MODELVIEW_MATRIX * vec4(TANGENT, 0.0)).xyz);
	view_pos.z -= z_push;
	vec4 clip = PROJECTION_MATRIX * view_pos;
	vec2 dir = (PROJECTION_MATRIX * vec4(view_n, 0.0)).xy * VIEWPORT_SIZE; // direction in pixels
	dir = normalize(dir + vec2(1e-6));
	float dist_scale = clamp(ref_distance / max(-view_pos.z, 0.01), width_clamp.x, width_clamp.y);
	float w = width_px * dist_scale * VIEWPORT_SIZE.y / reference_height;
	w *= min(COLOR.a * 2.0, 1.0); // ink mask: 0 = no line (teeth, inside of a mouth). A mesh with no colours reads 1
	// The sun's shadow map is drawn with an orthographic projection: no hull there, or it would
	// cast a fat shadow. Godot 4.8 has no built-in that says "this is the shadow pass". This only
	// works while the game camera is perspective (the battle camera is).
	if (PROJECTION_MATRIX[3][3] == 1.0) {
		w = 0.0;
	}
	clip.xy += dir * w * 2.0 / VIEWPORT_SIZE * clip.w;
	POSITION = clip;
}

void fragment() {
	ALBEDO = outline_color.rgb;
	if (dissolve > 0.0) {
		float margin = dissolve_margin();
		if (margin < 0.0) {
			discard;
		}
		if (margin < dissolve_edge_width) {
			ALBEDO = dissolve_edge_color.rgb;
		}
	}
}
