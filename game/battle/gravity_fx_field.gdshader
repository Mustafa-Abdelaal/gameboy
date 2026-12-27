shader_type spatial;
// A gravity field lying on the floor (FLAT): a black middle, dark translucent rings round it with a faint net of
// cells, and a circle of long tapering dashes of light at the edge. It spreads out from the middle. Radii are shares
// of half the layer's size. Premultiplied, so the dark parts cover a bright floor and the dashes add light.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform vec3 color_middle : source_color = vec3(0.004, 0.0, 0.006);
uniform vec3 color_dark : source_color = vec3(0.09, 0.0, 0.05);
uniform vec3 color_tint : source_color = vec3(0.32, 0.01, 0.17);
uniform vec3 color_net : source_color = vec3(0.9, 0.12, 0.5);
uniform vec3 color_dash : source_color = vec3(1.0, 0.06, 0.42);
uniform vec3 color_dash_hot : source_color = vec3(1.0, 0.75, 0.95);
uniform sampler2D dash_picture : repeat_disable, filter_linear, hint_default_white; // one dash, its thick middle in the middle
uniform float middle_radius = 0.34;
uniform float field_radius = 0.82;
uniform float middle_cover = 0.96;
uniform float tint_cover = 0.8;
uniform float bands = 0.6;          // how much darker the inner rings are
uniform float cells = 26.0;         // cells across the whole layer
uniform float net = 0.16;           // strength of the lines between the cells
uniform float spread_time = 0.4;    // seconds until it is fully open
uniform float dashes = 13.0;        // round the circle
uniform float dash_radius = 0.88;
uniform float dash_width = 0.028;
uniform float dash_wave = 0.012;
uniform float dash_energy = 3.0;
uniform float dash_turn = 0.04;     // turns a second
uniform float glow_reach = 0.05;
uniform float glow = 0.35;

// Distance to the nearest edge of a six-sided cell: 0 on the edge, 0.5 in the middle.
float cell_edge(vec2 p) {
	vec2 s = vec2(1.0, 1.7320508);
	vec2 a = mod(p, s) - s * 0.5;
	vec2 b = mod(p - s * 0.5, s) - s * 0.5;
	vec2 g = abs(dot(a, a) < dot(b, b) ? a : b);
	return 0.5 - max(dot(g, s * 0.5), g.x);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x) / TAU + 0.5;
	float open = 1.0 - pow(1.0 - clamp(fx_age / spread_time, 0.0, 1.0), 3.0);
	float rough = gfx_ring_noise(vec2(ang * 9.0, 2.0 + fx_age * 0.4), 9.0) * 0.6 + gfx_ring_noise(vec2(ang * 27.0, 7.0), 27.0) * 0.4 - 0.5;
	float edge = max(field_radius * open, 0.001);
	float inside = 1.0 - smoothstep(edge * 0.86, edge, r + rough * 0.07);
	float steps = smoothstep(0.62, 0.6, r / edge + rough * 0.03) * 0.6 + smoothstep(0.82, 0.8, r / edge) * 0.4;
	vec3 body = mix(color_tint, color_dark, steps * bands);
	float middle = 1.0 - smoothstep(middle_radius * open * 0.55, middle_radius * open + 0.001, r + rough * 0.1);
	float line = 1.0 - smoothstep(0.02, 0.07, cell_edge(p * cells * 0.5));
	body = mix(body, color_middle, middle) + color_net * line * net * (1.0 - middle * 0.75);
	float cover = inside * mix(tint_cover, middle_cover, middle);
	vec3 light = vec3(0.0);
	// The rim that runs ahead while it opens.
	light += color_dash * exp(-abs(r - edge) * 22.0) * (1.0 - open) * 1.6;
	// The dashes.
	float at = dash_radius * open + (gfx_ring_noise(vec2(ang * 6.0, 4.0 + fx_age), 6.0) - 0.5) * 2.0 * dash_wave;
	float u = fract(ang + fx_age * dash_turn) * dashes;
	float id = floor(u);
	float share = mix(0.55, 1.0, gfx_hash(vec2(id, 3.0)));
	float along = (fract(u) - 0.5) / share + 0.5;
	float seen = step(0.0, along) * step(along, 1.0);
	float across = (r - at) / dash_width;
	vec4 t = textureLod(dash_picture, vec2(along, clamp(across * 0.5 + 0.5, 0.0, 1.0)), 0.0);
	float hot = min(t.r, min(t.g, t.b)) * step(abs(across), 1.0) * seen;
	float full = max(t.r, max(t.g, t.b)) * step(abs(across), 1.0) * seen;
	float taper = clamp(1.0 - pow(abs(along - 0.5) * 2.0, 2.0), 0.0, 1.0) * seen;
	light += (color_dash * full + color_dash_hot * hot) * dash_energy;
	light += color_dash * glow * exp(-abs(r - at) / glow_reach) * (0.25 + taper);
	light *= 1.0 - smoothstep(0.94, 1.0, r);
	float alpha = clamp(cover, 0.0, 1.0) * fx_fade;
	ALBEDO = body * alpha + light * open * fx_fade;
	ALPHA = alpha;
}
