// How Madara's fire is drawn, shared by its wall, its jet, his breath and its small flames: pointed yellow petals with orange between them,
// bursting outward from one point under the floor. The picture is a fan (tools/fx/make_madara_fire.py): across = the
// angle around that point, up = the logarithm of the distance to it.
uniform sampler2D petals : filter_linear_mipmap, repeat_enable;
uniform sampler2D petal_roots : filter_nearest, repeat_enable;  // the same picture, never blended between two petals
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
const float FAN_SMALL = 0.46;  // the smaller petals inside the large ones
const float FAN_FINE = 0.24;  // the finest detail is never coarser than this
const float FINE_PIXELS = 210.0;  // one picture of the finest detail covers about this many points of the screen

// The colour of the fire from cold (0, the dark gaps) to hot (1, the pale hearts). `cool` 1 = the darker fire behind.
vec3 heat_colour(float heat, float cool) {
	float h = heat - cool * 0.2;
	vec3 c = mix(colour_dark * 0.62, colour_deep * vec3(1.0, 0.8, 1.0), smoothstep(0.08, 0.24, h));
	c = mix(c, colour_orange, smoothstep(0.22, 0.38, h));
	c = mix(c, colour_gold, smoothstep(0.4, 0.5, h));
	c = mix(c, colour_yellow, smoothstep(0.52, 0.64, h));
	return mix(c, colour_core, smoothstep(0.72, 0.9, h));
}

// Fine tongues that stay as fine on the screen however close the camera is: two sizes a factor 2 apart, blended by the
// distance. `polar` = angle and logarithm of the distance, `out_by` = how far the fire has run outward in the same units.
float fine_fire(vec2 polar, float out_by) {
	float want = log2(clamp(length(vec2(dFdx(polar.y), dFdy(polar.y))) * FINE_PIXELS, 0.0005, FAN_FINE));
	float size = exp2(floor(want));
	vec2 at = vec2(polar.x, out_by - polar.y);
	return mix(texture(petals, at / size + 0.37).r, texture(petals, at / (size * 2.0) + 0.37).r, fract(want));
}

// The fire at `m` (metres from the foot of its middle, y up), bursting from `depth` metres below. Its outline is the
// half ellipse `reach`, tested where each petal is rooted, so its edge is made of petals. `cool` 1 = the darker fire
// behind. `heart` = metres around the foot that are nearly white. In w: above 0.5 is fire, a slope at the edge.
vec4 fire(vec2 m, float depth, vec2 reach, float seed, float cool, float heart, float gone) {
	vec2 p = m + vec2(0.0, depth);
	vec2 polar = vec2(atan(p.x, p.y), log(max(length(p), 0.001)));
	float run = flow * FAN;
	vec2 soft = vec2(texture(petals, m / (depth * 4.4) + vec2(seed, -flow * 0.45)).g,
			texture(petals, m / (depth * 1.7) + vec2(-seed, -flow * 1.1)).g) - 0.5;
	polar += vec2(soft.x * 0.05 + soft.y * 0.035, soft.y * 0.04);
	vec2 at = vec2(polar.x / FAN + seed, polar.y / FAN - flow);
	vec4 s = texture(petals, vec2(at.x, -at.y));
	float small = texture(petals, vec2(polar.x / FAN_SMALL + seed * 5.0, (run * 1.3 - polar.y) / FAN_SMALL)).r;
	float fine = fine_fire(polar + seed, run * 1.7);
	float detail = (small - 0.5) * 0.62 + (fine - 0.5) * 0.38;  // -0.5 to 0.5
	// The root, rounded to the grid the picture was drawn on, so every point of a petal finds the same one.
	vec2 texel = (floor(vec2(at.x, -at.y) * 1024.0) + 0.25) / 1024.0;
	vec2 root_at = vec2(texel.x, -texel.y) + texture(petal_roots, vec2(at.x, -at.y)).ba - vec2(0.5, 0.9);
	root_at = round(root_at * ROOT_GRID) / ROOT_GRID;
	float angle = (root_at.x - seed) * FAN;
	vec2 root = exp((root_at.y + flow) * FAN) * vec2(sin(angle), cos(angle)) - vec2(0.0, depth);
	vec2 share = vec2(root.x, max(root.y, 0.0)) / max(reach, vec2(0.001));
	// Narrower at the foot: the low petals at the sides lean out over a rounded edge.
	share.x *= 1.35 - 0.35 * min(share.y * 2.5, 1.0);
	// Every petal goes out at its own moment; just before, only its yellow is left.
	float last = texture(petal_roots, vec2(root_at.x, -root_at.y)).g * 0.75 + 0.25 * (1.0 - min(share.y, 1.0)) - gone * 1.1;
	// The outline breaks into pointed tongues that move with the fire, and outside it a petal thins out towards its own
	// middle. The small and fine tongues fray it once more.
	float tongue = 1.0 - abs(fract(atan(p.x, p.y) * 7.0 + soft.x * 1.6 + seed * 7.0 - flow * 0.4) * 2.0 - 1.0);
	float over = length(vec2(m.x, max(m.y, 0.0)) / max(reach, vec2(0.001))) - 1.0 - 0.34 * tongue * tongue;
	float inside = 0.26 * s.r + detail * 0.22 - over;
	inside = min(inside, s.r + detail * 0.7 - 0.5 * smoothstep(0.7, 0.95, dot(share, share)));
	// No holes in the middle of the fire, least of all in the darker sheet at the back.
	inside = max(inside, (0.1 + cool * 0.5) * (1.0 - smoothstep(0.45, 0.8, dot(share, share))));
	if (gone > 0.0) {
		inside = min(inside, (last - 0.1 * (1.0 - s.r)) * 1.5 + detail * 0.5 * min(gone * 4.0, 1.0));
	}
	if (dot(share, share) > 1.0) {
		inside = -1.0;
	}
	// Large petals with stains, on them the smaller ones, on those the finest: pale hearts and dark gaps at every size.
	float heat = 0.22 + 0.42 * smoothstep(0.2, 0.8, s.r) + (s.g - 0.5) * 0.3 + detail * 0.36 + soft.x * 0.5 + soft.y * 0.2;
	// Between the petals the fire behind them shows, with licks of its own: no brown line round each petal, no flat colour.
	heat = max(heat, 0.31 + detail * 0.42 + soft.y * 0.25);
	heat += 0.6 * (1.0 - smoothstep(heart * 0.3, heart + 0.001, length(m))) * step(0.001, heart);
	return vec4(heat_colour(heat, cool), clamp(0.5 + inside * 2.0, 0.0, 1.0));
}
