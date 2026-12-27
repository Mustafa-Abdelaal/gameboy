shader_type spatial;
// A thing made of light (MESH): the whole shape glows, whiter where it faces the camera, with a web of bright veins
// from a picture. `puff` lays the light a little outside the real thing, so it covers it. It starts white-hot and
// settles to the glassy colour over `settle` seconds.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform vec3 color_body : source_color = vec3(1.0, 0.25, 0.85);
uniform vec3 color_hot : source_color = vec3(1.0, 0.85, 1.0);
uniform sampler2D web : repeat_enable, filter_linear_mipmap, hint_default_black;
uniform float web_repeat = 3.0;
uniform float web_strength = 0.8;
uniform float energy_start = 4.0;
uniform float energy_end = 1.3;
uniform float settle = 0.4;
uniform float cover_start = 1.0;
uniform float cover_end = 0.85;
uniform float puff_start = 0.02;  // metres
uniform float puff_end = 0.004;
uniform float rim = 1.0;          // how much whiter the outline is

void vertex() {
	float k = smoothstep(0.0, settle, fx_age);
	VERTEX += NORMAL * mix(puff_start, puff_end, k);
}

void fragment() {
	float k = smoothstep(0.0, settle, fx_age);
	float edge = 1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	vec4 t = texture(web, UV * web_repeat + vec2(fx_age * 0.1, 0.0));
	float veins = max(t.r, max(t.g, t.b)) * web_strength;
	vec3 col = mix(color_body, color_hot, clamp(max(1.0 - k, veins + pow(edge, 2.5) * rim), 0.0, 1.0));
	ALBEDO = col * mix(energy_start, energy_end, k) * fx_fade;
	ALPHA = mix(cover_start, cover_end, k) * fx_fade;
}
