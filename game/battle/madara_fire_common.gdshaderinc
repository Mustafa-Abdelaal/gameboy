// How Madara's fire is drawn, shared by its wall and its small flames: pointed yellow petals with orange between them,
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
const float FAN = 2.0;  // one picture = this many radians, and a factor e^FAN in distance

// The fire at `m` (metres from the foot of its middle, y up), bursting from `depth` metres below. Its outline is the
// half ellipse `reach`, tested where each petal is rooted: a petal is drawn whole or not at all, so no edge is cut.
// `cool` 1 = the darker fire behind. `heart` = metres around the foot that are nearly white. Below 0 in w = nothing here.
vec4 fire(vec2 m, float depth, vec2 reach, float seed, float cool, float heart, float gone) {
	vec2 p = m + vec2(0.0, depth);
	vec2 soft = texture(petals, m / (depth * 4.4) + vec2(seed, -flow * 0.3)).gg - 0.5;
	vec2 at = vec2(atan(p.x, p.y) / FAN + soft.x * 0.02 + seed, log(max(length(p), 0.001)) / FAN - flow);
	vec4 s = texture(petals, vec2(at.x, -at.y));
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
	// middle: the edge of the wall is never a smooth arc, its ends are points and no loose scrap floats off.
	float tongue = 1.0 - abs(fract(atan(p.x, p.y) * 7.0 + soft.x * 1.6 + seed * 7.0 - flow * 0.4) * 2.0 - 1.0);
	float over = length(vec2(m.x, max(m.y, 0.0)) / max(reach, vec2(0.001))) - 1.0 - 0.34 * tongue * tongue;
	if (dot(share, share) > 1.0 || over > 0.26 * s.r || (gone > 0.0 && last < 0.1 * (1.0 - s.r))) {
		return vec4(0.0, 0.0, 0.0, -1.0);
	}
	float patches = texture(petals, m / vec2(depth * 7.0, depth * 5.0) + vec2(seed * 3.0, -flow * 0.4)).g;
	vec3 c = mix(mix(colour_orange, colour_deep, cool), mix(colour_deep, colour_dark, cool), smoothstep(0.62, 0.7, patches) * 0.8);
	vec3 inside = mix(mix(colour_gold, colour_orange, cool), mix(colour_yellow, colour_orange, cool), smoothstep(0.15, 0.6, s.g));
	inside = mix(inside, mix(colour_core, colour_gold, cool), smoothstep(0.6, 1.0, s.g));
	float hot = 1.0 - smoothstep(heart * 0.4, heart, length(m));
	inside = mix(inside, colour_core * 1.25, hot);
	float line = clamp(fwidth(s.r), 0.03, 0.4);
	return vec4(mix(c, inside, smoothstep(0.5 - line, 0.5 + line, s.r)), 1.0);
}
