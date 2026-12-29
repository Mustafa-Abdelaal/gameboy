shader_type spatial;
// The light a falling blade leaves behind. The mesh is the surface the blade really sweeps in the clip "four_blades"
// (make_four_blades.py): UV.x = the second of the clip the blade was there, UV.y = along the blade, 0 near the fist, 1 the tip.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled, blend_mix;

// the second of the clip that is showing
instance uniform float moment = -10.0;
#include "susanoo_common.gdshaderinc"
uniform vec3 pale_color = vec3(0.10, 1.35, 2.9);
uniform vec3 mid_color = vec3(0.01, 0.62, 2.6);
uniform vec3 rag_color = vec3(0.0, 0.14, 2.2);
// seconds a stretch of the trail lives, and the seconds the first stretch takes to appear
uniform float life = 0.17;
uniform float starts = 0.05;
// it is nothing this near to the camera and whole from there on (metres): a camera may stand in its way
uniform vec2 lens_free = vec2(3.5, 7.0);
// where the band begins along the blade, and how deep its two edges are torn (shares of the blade)
uniform float inner = 0.24;
uniform float inner_torn = 0.42;
uniform float outer_torn = 0.20;

void fragment() {
	float age = moment - UV.x;
	if (age < 0.0 || age > life) {
		discard;
	}
	float gone = age / life;
	// spots drawn out along the way of the cut
	vec2 at = vec2(UV.x * 95.0, UV.y * 13.0);
	// bent, or the cells of the noise lie square to the blade and the trail falls apart in blocks
	vec2 bent = vec2(noise3(vec3(at * 0.45, 31.0)), noise3(vec3(at * 0.45, 37.0))) - 0.5;
	at += bent * vec2(5.0, 3.6) + vec2(at.y * 0.7, 0.0);
	float big = noise3(vec3(at.x, at.y * 0.55, 1.0));
	float small = noise3(vec3(at.x * 2.6, at.y * 2.2, 5.0));
	float torn = big * 0.6 + small * 0.4;
	float edge_in = noise3(vec3(at.x * 1.7, at.y * 0.8, 11.0)) * 0.6 + noise3(vec3(at.x * 5.0, at.y * 1.6, 13.0)) * 0.4;
	float edge_out = noise3(vec3(at.x * 2.2, 0.5, 21.0)) * 0.5 + noise3(vec3(at.x * 6.5, 0.5, 23.0)) * 0.5;
	// a broad band with two torn edges; it gets narrower and full of holes while it goes out
	float late = smoothstep(0.35, 1.0, gone);
	float inside = min(UV.y - inner - inner_torn * edge_in - 0.30 * late, 0.995 - outer_torn * edge_out - 0.10 * late - UV.y);
	inside = min(inside, (torn - late * 0.95 + 0.12) * 0.5);
	inside -= 0.4 * (1.0 - smoothstep(0.0, starts, UV2.x));
	float cover = smoothstep(0.0, mix(0.02, 0.16, late), inside);
	// blue rags hang on the band
	float rags = smoothstep(0.0, mix(0.03, 0.22, late), inside + 0.13 * small) * (1.0 - 0.6 * gone);
	vec3 band = mix(mid_color, pale_color, smoothstep(0.36, 0.50, torn + 0.08 * (1.0 - gone)));
	ALBEDO = mix(rag_color, band, cover);
	ALPHA = max(cover * 0.94, rags * 0.62) * (1.0 - smoothstep(0.55, 1.0, gone)) * smoothstep(lens_free.x, lens_free.y, length(VERTEX));
}
