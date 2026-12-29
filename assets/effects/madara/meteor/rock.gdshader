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
uniform vec3 under_light : source_color = vec3(0.36, 0.38, 0.38);
uniform vec3 edge_light : source_color = vec3(0.80, 0.84, 0.82);
uniform vec3 air : source_color = vec3(0.60, 0.62, 0.59);
uniform float bright = 1.0;
instance uniform float haze : hint_range(0.0, 1.0) = 0.0;       // 1 = lost in the air between it and the camera
instance uniform float day : hint_range(0.0, 1.0) = 1.0;        // 0 = in the full shade of the other rock
instance uniform float crack : hint_range(0.0, 1.0) = 0.0;      // pale dust shoots out along the lines where it will break, from crack_from on
uniform vec3 crack_from = vec3(0.0, 1.0, 0.0);         // seen from its middle, in the rock's own space: where the blow lands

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
	vec3 light = mix(under_light, sky_light, up) * mix(0.35, 1.0, open) + key_light * key * mix(0.45, 1.0, open) * 1.15 + sky_light * low * 0.75 * open;
	colour *= light;

	// fresh stone, drawn as in the anime: two plain tones, light and shade, with thin dark cracks
	float lit = smoothstep(-0.02, 0.10, dot(flat_world, from) + (torn - 0.4) * 0.10);
	float line_ = 0.0;
	vec3 wobble = (vec3(noise(at * 9.0), noise(at * 9.0 + 31.0), noise(at * 9.0 + 67.0)) - 0.5) * 0.022;
	for (int i = 0; i < 9; i++) {
		vec3 k = vec3(float(i) + 1.0, float(i) * 3.0 + 5.0, float(i) * 7.0 + 2.0);
		vec3 across = normalize(vec3(hash(k), hash(k + 20.0), hash(k + 40.0)) * 2.0 - 1.0);
		float off = abs(dot(at + wobble, across) - (hash(k + 60.0) * 1.3 - 0.65));
		float there = smoothstep(0.42, 0.56, noise(at * 3.1 + k));                                       // each line runs only part of the way
		line_ = max(line_, (1.0 - smoothstep(0.0025, 0.0025 + max(fwidth(off), 0.0015) * 1.5, off / max(there, 0.05))) * step(0.02, there));
	}
	vec3 fresh = mix(broken_dark, broken_light, lit) * (0.78 + 0.28 * grain + 0.30 * min(torn, 0.5)) * (0.90 + 0.10 * smoothstep(-0.6, 0.8, flat_world.y)) * mix(1.0, 0.30, line_);
	colour = mix(colour, fresh, cut);

	// the speckled pale edge where it turns away from the camera
	float facing = clamp(dot(mix(ball, flat_world, cut), eye), 0.0, 1.0);
	float rim = pow(1.0 - facing, 2.4) * (1.0 - cut);
	colour += edge_light * rim * smoothstep(0.38, 0.72, light_stone * 0.6 + grain * 0.5) * smoothstep(-0.9, 0.4, dot(ball, from)) * 0.75;

	// the crack: a torn pale line that races away from the blow
	float gone = acos(clamp(dot(way, normalize(crack_from)), -1.0, 1.0)) / 3.1416;
	float ahead = smoothstep(0.0, 0.25, crack * 1.3 - gone);
	float line = COLOR.r * ahead * (1.0 - cut);
	float teeth = 1.0 - abs(noise(at * 34.0) * 2.0 - 1.0);            // sharp points, so the dust stands off the line like torn flames
	float need = 0.92 - 0.78 * teeth * teeth * teeth + 0.25 * (noise(at * 80.0) - 0.5);
	float dust = smoothstep(0.0, 0.03, line - need);
	float shade = smoothstep(0.47, 0.53, noise(at * 13.0 + 5.0));     // two plain greys, as drawn in the anime
	colour = mix(colour, mix(vec3(0.27), vec3(0.47, 0.48, 0.48), shade), dust);

	// seen through air: its middle stays dark, the air lies on the upper part in soft upright streaks and along the edge
	float streaks = 0.55 + 0.9 * smoothstep(0.30, 0.75, noise(vec3(ball.x * 5.0, 3.0, ball.z * 5.0)));
	float veil = smoothstep(-0.80, 0.10, ball.y) * streaks + 0.55 * pow(1.0 - facing, 1.5);
	colour += edge_light * haze * pow(1.0 - facing, 1.6) * (1.0 - cut) * smoothstep(0.30, 0.65, light_stone * 0.6 + grain * 0.5) * 0.35;
	ALBEDO = mix(colour * bright * mix(0.30, 1.0, day), air, clamp(haze * mix(veil, 1.0, haze * haze * haze), 0.0, 1.0));
}
