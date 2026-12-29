shader_type spatial;
render_mode unshaded, fog_disabled, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// The cloud a meteor comes through: two sheets round the place where it breaks through (make_meteor_parts.py: UV = how far out and which
// sheet). The rock pushes the cloud outward, so its patches travel with it, pile up to a white torn edge and bend round the rock.
#include "noise.gdshaderinc"

uniform float reach = 7.0;                  // how wide the cloud is, in radii of the rock
uniform float widest = 1.62;                // how wide the hole gets, in radii of the rock
uniform float drift = 0.02;
uniform vec3 white : source_color = vec3(0.93, 0.94, 0.97);
uniform vec3 grey : source_color = vec3(0.64, 0.66, 0.75);
uniform vec3 dark : source_color = vec3(0.54, 0.56, 0.68);
instance uniform float open = 0.0;
instance uniform float fade = 1.0;
instance uniform float gloom = 0.0;
instance uniform float wall = 1.0;

varying vec2 side;
varying float rest;        // where this bit of cloud was before the rock came
varying float sheet;

float hole() {
	return widest * open;
}

void vertex() {
	side = VERTEX.xz;
	rest = UV.x * reach;
	sheet = UV.y;
	float from = hole() * mix(1.0, 0.93, sheet);
	float r = from + rest * (reach - from) / reach;
	float off = r - from;
	// before it opens the rock presses the cloud down; once open the edge stands up like the wall of a bowl
	float dent = -0.09 * exp(-rest * rest * 1.1) * smoothstep(0.0, 0.12, open) * (1.0 - smoothstep(0.12, 0.5, open));
	float edge = 0.20 * exp(-off * 1.5) * smoothstep(0.1, 0.7, open);
	VERTEX = vec3(side.x * r, dent + edge - 0.10 * wall * off * off - 0.16 * sheet, side.y * r);
}

void fragment() {
	vec2 way = normalize(side + vec2(0.00001));
	float from = hole();
	float off = rest * (reach - from) / reach;
	float bent = smoothstep(0.0, 0.35, open) * exp(-off * 0.75);          // how much it lies round the rock in streaks
	vec3 patches = vec3(way.x * rest, sheet * 3.0, way.y * rest) * 1.15 + vec3(TIME * drift, 0.0, TIME * drift * 0.6);
	vec3 streaks = vec3(way * 2.6 + 9.0, off * 5.0 + sheet * 4.0);
	float body = mix(fbm(patches * vec3(1.0, 1.0, 1.7) + fbm(patches * 1.7, 3) * 1.1, 5), fbm(streaks + fbm(patches * 1.3, 3) * 0.9, 5), bent);

	// the torn edge
	float torn = (fbm(vec3(way * 5.0, off * 2.0 + sheet * 7.0), 5) - 0.5) * 0.75 + (fbm(vec3(way * 17.0, off * 6.0 + sheet), 3) - 0.5) * 0.22;
	float edge = off + torn * smoothstep(0.0, 0.3, open) * mix(1.0, 1.5, sheet) - 0.10 * open;
	float soft = max(fwidth(edge), 0.004) * 1.5;
	float here = open > 0.001 ? smoothstep(0.0, soft + 0.012, edge) : 1.0;

	float light = smoothstep(0.38, 0.66, body);
	vec3 colour = mix(dark, grey, smoothstep(0.28, 0.52, body));
	colour = mix(colour, white, light * 0.55);
	// near the hole the sky behind shines through it
	float glow = exp(-max(edge, 0.0) * 2.1) * smoothstep(0.05, 0.6, open);
	colour = mix(colour, mix(grey, white, 0.35 + 0.65 * smoothstep(0.30, 0.52, body)), min(glow * 1.5, 1.0));
	// before it opens, the shadow of what is coming
	colour *= 1.0 - 0.45 * exp(-rest * rest * 0.9) * (1.0 - smoothstep(0.1, 0.5, open)) * smoothstep(0.0, 0.05, open);

	// the lower sheet is only rags
	float rag = smoothstep(0.50, 0.60, body + 0.10 * bent) * exp(-off * 0.5);
	ALBEDO = colour * mix(1.0, 0.42, gloom);
	ALPHA = here * mix(smoothstep(0.24, 0.36, body + 0.2 * bent), rag, step(0.5, sheet)) * (1.0 - smoothstep(mix(0.55, 0.8, wall), 1.0, rest / reach)) * fade;
}
