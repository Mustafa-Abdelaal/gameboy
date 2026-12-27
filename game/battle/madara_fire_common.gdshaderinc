// How Madara's fire is drawn, shared by its wall, its jet, his breath and its small flames: large round yellow lobes with flat orange between them,
// bursting outward from one point under the floor. The picture is a fan (tools/fx/make_madara_fire.py): across = the
// angle around that point, up = the logarithm of the distance to it.
uniform sampler2D petals : filter_linear_mipmap, repeat_enable;
uniform sampler2D petal_roots : filter_nearest, repeat_enable;  // the same picture, never blended between two lobes
uniform vec3 colour_core : source_color;
uniform vec3 colour_yellow : source_color;
uniform vec3 colour_gold : source_color;
uniform vec3 colour_orange : source_color;
uniform vec3 colour_deep : source_color;
uniform vec3 colour_dark : source_color;
uniform float time_s = 0.0;
// How far the fire has burst outward, in pictures.
uniform float flow = 0.0;

const float ROOT_GRID = 64.0;  // as in the drawing tool
const float FAN = 1.35;  // one picture = this many radians, and a factor e^FAN in distance
const float FAN_SMALL = 0.46;  // the small tongues along the border of the large lobes

// The colour of the fire from cold (0, the dark gaps) to hot (1, the pale hearts), in flat tones. `cool` 1 = the darker
// fire behind.
vec3 heat_colour(float heat, float cool) {
	float h = heat - cool * 0.13;
	vec3 c = mix(colour_dark * 0.62, colour_deep * vec3(1.0, 0.8, 1.0), smoothstep(0.08, 0.2, h));
	c = mix(c, colour_orange, smoothstep(0.24, 0.34, h));
	c = mix(c, colour_gold, smoothstep(0.42, 0.5, h));
	c = mix(c, colour_yellow, smoothstep(0.5, 0.64, h));
	return mix(c, colour_core, smoothstep(0.66, 1.0, h));
}

// The fire at `m` (metres from the foot of its middle, y up), bursting from `depth` metres below. Its outline is the
// half ellipse `reach`, tested where each lobe is rooted, so its edge is made of whole lobes. `cool` 1 = the darker fire
// behind. `heart` = metres around the foot that are nearly white. In w: above 0.5 is fire, a slope at the edge.
vec4 fire(vec2 m, float depth, vec2 reach, float seed, float cool, float heart, float gone) {
	vec2 p = m + vec2(0.0, depth);
	float far = length(p) / depth;
	vec2 polar = vec2(atan(p.x, p.y), log(max(length(p), 0.001)));
	float soft = texture(petals, m / (depth * 4.4) + vec2(seed, -flow * 0.45)).g - 0.5;
	polar += vec2(soft * 0.07, soft * 0.05);
	vec2 at = vec2(polar.x / FAN + seed, polar.y / FAN - flow);
	vec4 s = texture(petals, vec2(at.x, -at.y));
	vec2 small = texture(petals, vec2(polar.x / FAN_SMALL + seed * 5.0, (flow * FAN * 1.3 - polar.y) / FAN_SMALL)).rg - 0.5;
	// Small tongues only along the border of a lobe, and only away from the foot, where the lobes are small themselves.
	float border = 1.0 - abs(s.r * 2.0 - 1.0);
	float edge = s.r - 0.53 + small.x * 0.4 * border * smoothstep(1.0, 1.8, far);
	float line = max(fwidth(edge), 0.05);
	float body = smoothstep(-line, line, edge);
	// The root, rounded to the grid the picture was drawn on, so every point of a lobe finds the same one.
	vec2 texel = (floor(vec2(at.x, -at.y) * 1024.0) + 0.25) / 1024.0;
	vec2 root_at = vec2(texel.x, -texel.y) + texture(petal_roots, vec2(at.x, -at.y)).ba - vec2(0.5, 0.9);
	root_at = round(root_at * ROOT_GRID) / ROOT_GRID;
	float angle = (root_at.x - seed) * FAN;
	vec2 root = exp((root_at.y + flow) * FAN) * vec2(sin(angle), cos(angle)) - vec2(0.0, depth);
	vec2 share = vec2(root.x, max(root.y, 0.0)) / max(reach, vec2(0.001));
	// Narrower at the foot: the low lobes at the sides lean out over a rounded edge.
	share.x *= 1.35 - 0.35 * min(share.y * 2.5, 1.0);
	float rim = dot(share, share);  // 1 = rooted on the outline
	// Towards its edge the fire is only its lobes, frayed; in the middle the flat orange between them is fire too.
	float over = length(vec2(m.x, max(m.y, 0.0)) / max(reach, vec2(0.001))) - 1.0;
	float inside = 0.3 - over + small.x * 0.25;
	inside = min(inside, mix(0.5, edge, smoothstep(0.55, 0.85, rim)));
	inside = max(inside, (0.1 + cool * 0.5) * (1.0 - smoothstep(0.45, 0.8, rim)));
	if (gone > 0.0) {
		// Every lobe goes out at its own moment, the orange between them first.
		float last = texture(petal_roots, vec2(root_at.x, -root_at.y)).g * 0.75 + 0.25 * (1.0 - min(share.y, 1.0)) - gone * 1.1;
		inside = min(inside, (last - 0.25 * (1.0 - body)) * 1.5 + small.x * 0.5 * min(gone * 4.0, 1.0));
	}
	if (rim > 1.0) {
		inside = -1.0;
	}
	// Two layers: the lobes with soft pale puffs inside, and flat orange between them, a little deeper high up.
	float puff = (s.g - 0.5) * 0.75 + small.y * 0.35 + soft * 0.35;
	float gap = 0.37 + soft * 0.2 + (s.g - 0.5) * 0.1 - 0.1 * smoothstep(2.4, 3.4, far) * smoothstep(-0.05, 0.15, -soft);
	float heat = mix(gap, 0.64 + puff * 0.95 * smoothstep(0.0, 0.3, edge), body);
	if (heart > 0.0) {
		heat += 0.35 * (1.0 - smoothstep(heart * 0.2, heart, length(m)));
	}
	return vec4(heat_colour(heat, cool), clamp(0.5 + inside * 2.0, 0.0, 1.0));
}
