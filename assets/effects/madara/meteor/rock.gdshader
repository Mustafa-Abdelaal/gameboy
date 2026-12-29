shader_type spatial;
render_mode unshaded, fog_disabled;
// The stone of Madara's two meteors (pipeline/madara/make_meteor_rock.py). Its own light, so it looks the same whatever the arena's
// lights do. Shape and colour come from two cube maps made for this one rock, looked up by the direction from its middle, so a block that
// flies away keeps its own piece of the surface. Two photo textures add the grain that is only seen from very close.

#include "noise.gdshaderinc"

uniform samplerCube bumps : filter_linear_mipmap_anisotropic;
uniform samplerCube tones : filter_linear_mipmap_anisotropic;
uniform sampler2D pits : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pits_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cracks : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cracks_normal : filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 stone : source_color = vec3(0.45, 0.47, 0.43);
uniform vec3 earth : source_color = vec3(0.45, 0.44, 0.385);
uniform vec3 broken_light : source_color = vec3(0.455, 0.455, 0.42);     // a broken side in the light
uniform vec3 broken_dark : source_color = vec3(0.235, 0.235, 0.265);    // and one in the shade
uniform vec3 key_from = vec3(-0.55, 0.35, 0.60);      // where the light comes from, in the world
uniform vec3 key_light : source_color = vec3(0.98, 0.99, 0.94);
uniform vec3 sky_light : source_color = vec3(0.56, 0.62, 0.68);
uniform vec3 under_light : source_color = vec3(0.42, 0.44, 0.43);
uniform vec3 edge_light : source_color = vec3(0.80, 0.84, 0.82);
uniform vec3 air : source_color = vec3(0.60, 0.63, 0.63);
uniform float bright = 1.0;
uniform float relief_strength = 2.2;      // how strongly large craters and cliffs stand out
instance uniform float haze : hint_range(0.0, 1.0) = 0.0;       // 1 = lost in the air between it and the camera
instance uniform float day : hint_range(0.0, 1.0) = 1.0;        // 0 = in the full shade of the other rock
instance uniform float crack : hint_range(0.0, 1.0) = 0.0;      // pale dust shoots out along the lines where it will break, from crack_from on
uniform vec3 crack_from = vec3(0.0, 1.0, 0.0);         // seen from its middle, in the rock's own space: where the blow lands

const float CRACK_REACH = 0.12;      // how far from a break COLOR.r reaches 0, in radii (REACH in make_meteor_rock.py)

varying vec3 at;
varying mat3 turn;
varying float inside;
varying vec3 side_way;

void vertex() {
	at = vec3(UV, UV2.x);
	inside = UV2.y;
	side_way = NORMAL;
	turn = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
}

vec4 tri(sampler2D map, vec3 p, vec3 w) {
	return texture(map, p.zy) * w.x + texture(map, p.xz) * w.y + texture(map, p.xy) * w.z;
}

// the bend of a normal map, laid on from three sides, as an offset in the rock's space
vec3 tri_bend(sampler2D map, vec3 p, vec3 w) {
	vec2 x = texture(map, p.zy).xy * 2.0 - 1.0;
	vec2 y = texture(map, p.xz).xy * 2.0 - 1.0;
	vec2 z = texture(map, p.xy).xy * 2.0 - 1.0;
	return vec3(0.0, x.y, x.x) * w.x + vec3(y.x, 0.0, y.y) * w.y + vec3(z.x, z.y, 0.0) * w.z;
}

void fragment() {
	vec3 way = normalize(at);
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 tone = texture(tones, way).rgb;
	vec3 n = normalize(texture(bumps, way).xyz * 2.0 - 1.0);
	// a broken side is one flat face
	vec3 flat_world = normalize(turn * side_way);
	float cut = step(0.5, inside);
	n = normalize(mix(n, flat_world * turn, cut));

	vec3 w = pow(abs(n), vec3(5.0));
	w /= w.x + w.y + w.z;
	mat3 other = mat3(vec3(0.80, 0.36, -0.48), vec3(-0.60, 0.48, -0.64), vec3(0.0, 0.80, 0.60));
	vec3 p = at * 4.3;
	vec3 q = other * at * 17.0;
	float torn = tri(cracks, p, w).r;
	float grain = tri(pits, q, w).r;
	vec3 bend = tri_bend(cracks_normal, p, w) * 0.45 + tri_bend(pits_normal, q, w) * 0.40;
	// only seen from very close: the same breaks and pits again, much smaller. Farther away than that they would only shimmer
	vec3 z = other * at * 31.0;
	float near = 1.0 - smoothstep(0.0012, 0.0040, length(fwidth(at)));
	torn = mix(torn, torn * (0.45 + 1.35 * tri(cracks, z, w).r), near);
	grain = mix(grain, grain * (0.55 + 0.95 * tri(pits, z * 2.3, w).r), near);
	bend += (tri_bend(cracks_normal, z, w) * 0.65 + tri_bend(pits_normal, z * 2.3, w) * 0.35) * near;
	vec3 world = normalize(turn * normalize(n + bend * mix(1.0, 0.35, cut)));
	vec3 ball = normalize(turn * way);

	float light_stone = tone.r;
	vec3 colour = mix(stone, earth, smoothstep(0.35, 0.8, tone.b)) * (0.12 + 1.35 * light_stone * light_stone + 0.25 * light_stone);
	colour *= (0.62 + 0.95 * min(torn, 0.55)) * (0.62 + 0.85 * grain);
	float open = smoothstep(0.12, 0.85, tone.g);

	vec3 from = normalize(key_from);
	float key = max(dot(world, from), 0.0) * smoothstep(-0.45, 0.25, dot(ball, from) + cut);
	float up = smoothstep(-0.8, 0.9, world.y * 0.65 + ball.y * 0.35);
	// a weak light from the other side, low: without it the underside is one dark patch
	float low = max(dot(world, normalize(vec3(-from.x, -0.55, -from.z * 0.4))), 0.0);
	// the large craters and cliffs: how much a wide piece of the surface leans to the light, more than the ball itself does. Without it the
	// fine grain hides them, and from far the rock is a plain ball
	vec3 wide = normalize(turn * normalize(textureLod(bumps, way, 4.5).xyz * 2.0 - 1.0));
	vec3 side_light = normalize(from + vec3(0.0, -0.25, 0.0));
	float lean = dot(wide, side_light) - dot(ball, side_light);
	float relief = mix(clamp(1.0 + lean * relief_strength, 0.35, 2.0), 1.0, cut);
	vec3 light = mix(under_light, sky_light, up) * mix(0.35, 1.0, open) + key_light * key * mix(0.45, 1.0, open) * 1.15 + sky_light * low * 0.75 * open;
	colour *= light * relief;

	// fresh stone, drawn as in the anime: chipped into flat pieces that each lean another way, in plain light and shade, thin dark lines between
	if (cut > 0.5) {
		vec3 grid = at * 3.1 + (vec3(noise(at * 7.0), noise(at * 7.0 + 31.0), noise(at * 7.0 + 67.0)) - 0.5) * 0.14;
		vec3 home = floor(grid);
		vec3 own = vec3(0.0);
		vec3 own_at = vec3(0.0);
		float first = 9.0;
		for (int i = 0; i < 27; i++) {
			vec3 cell = home + vec3(float(i % 3), float((i / 3) % 3), float(i / 9)) - 1.0;
			vec3 there = cell + vec3(hash(cell), hash(cell + 47.0), hash(cell + 83.0)) - grid;
			if (dot(there, there) < first) {
				first = dot(there, there);
				own = cell;
				own_at = there;
			}
		}
		float border = 9.0;
		for (int i = 0; i < 27; i++) {
			vec3 cell = home + vec3(float(i % 3), float((i / 3) % 3), float(i / 9)) - 1.0;
			vec3 there = cell + vec3(hash(cell), hash(cell + 47.0), hash(cell + 83.0)) - grid;
			if (distance(cell, own) > 0.5) {
				border = min(border, dot(0.5 * (there + own_at), normalize(there - own_at)));
			}
		}
		vec3 leaning = normalize(flat_world + (vec3(hash(own + 11.0), hash(own + 23.0), hash(own + 59.0)) - 0.5) * 1.1);
		float lit = smoothstep(0.05, 0.12, dot(leaning, from) + (torn - 0.4) * 0.15);
		float half_lit = smoothstep(0.50, 0.56, dot(leaning, from) + (torn - 0.4) * 0.15);
		float drawn = smoothstep(0.50, 0.68, noise(at * 5.0 + 3.0));                   // the lines run only part of the way
		float line_ = (1.0 - smoothstep(0.003 * drawn, 0.003 * drawn + max(fwidth(border), 0.003) * 1.3, border)) * drawn;
		vec3 fresh = mix(broken_dark, broken_light * (0.62 + 0.38 * half_lit), lit) * (0.70 + 0.34 * grain + 0.45 * min(torn, 0.5)) * mix(1.0, 0.28, line_);
		colour = fresh * mix(0.75, 1.0, smoothstep(-0.7, 0.6, flat_world.y));
	}

	// the speckled pale edge where it turns away from the camera
	float facing = clamp(dot(mix(ball, flat_world, cut), eye), 0.0, 1.0);
	float rim = pow(1.0 - facing, 2.4) * (1.0 - cut);
	colour += edge_light * rim * smoothstep(0.38, 0.72, light_stone * 0.6 + grain * 0.5) * smoothstep(-0.9, 0.4, dot(ball, from)) * 0.75;

	// the crack: dust shoots out along it, away from the blow, in long torn points; wide where the blow landed, thin at its tip
	vec3 blow = normalize(crack_from);
	float along = dot(way, blow);
	float gone = acos(clamp(along, -1.0, 1.0)) / 3.1416;
	float ahead = crack * 1.3 - gone;
	vec3 round_ = normalize(way - blow * along + 0.0001);
	float points = 1.0 - abs(noise(round_ * 17.0 + blow * gone * 15.0) * 2.0 - 1.0);
	points = 0.65 * points * points + 0.35 * noise(round_ * 48.0 + blow * gone * 34.0);
	float width = (0.003 + 0.017 * smoothstep(0.0, 0.60, ahead)) * (0.15 + 2.6 * points * points);
	float off = (1.0 - COLOR.r) * CRACK_REACH;
	float dust = (1.0 - smoothstep(width, width + max(fwidth(off), 0.0006), off)) * step(0.0, ahead - 0.10 * points) * (1.0 - cut) * step(0.001, crack);
	float shade = smoothstep(0.47, 0.51, noise(round_ * 11.0 + blow * gone * 9.0 + 5.0));      // two plain greys, as drawn in the anime
	colour = mix(colour, mix(vec3(0.23), vec3(0.45, 0.46, 0.46), shade), dust);

	// seen through air: its middle stays dark, the air lies on the upper part in soft upright streaks and along the edge
	float streaks = 0.30 + 1.1 * smoothstep(0.30, 0.75, noise(vec3(ball.x * 5.0, 3.0, ball.z * 5.0)));
	float veil = smoothstep(-0.70, 0.35, ball.y) * streaks + 0.55 * pow(1.0 - facing, 1.5);
	colour += edge_light * haze * pow(1.0 - facing, 1.6) * (1.0 - cut) * smoothstep(0.30, 0.65, light_stone * 0.6 + grain * 0.5) * 0.35;
	ALBEDO = mix(colour * bright * mix(0.30, 1.0, day), air, clamp(haze * mix(veil, 1.0, haze * haze * haze), 0.0, 1.0));
}
