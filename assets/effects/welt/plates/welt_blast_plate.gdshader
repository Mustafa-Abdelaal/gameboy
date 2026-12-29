shader_type spatial;
// The red line blows up on the enemy: magenta light fills the picture for a moment, then a wave of it runs from the
// enemy over the whole picture and bends what is behind it, bolts reach out, and dark shreds with pink edges fall.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

#include "welt_plate.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform vec4 magenta : source_color = vec4(1.0, 0.04, 0.5, 1.0);
uniform vec4 violet : source_color = vec4(0.5, 0.12, 1.0, 1.0);
uniform vec2 source_at = vec2(0.51, 0.34);
uniform float lead = 0.07; // seconds before the blow that the plate begins
uniform float seconds = 1.0;

void fragment() {
	float aspect = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	vec2 p = vec2((SCREEN_UV.x - 0.5) * aspect, SCREEN_UV.y - 0.5);
	vec2 rel = p - place(source_at.x, source_at.y, aspect);
	float r = length(rel);
	float t = age - lead;
	vec2 way_out = rel / max(r, 0.001);
	float torn = fbm(way_out * 2.3 + vec2(r * 1.5, -t * 2.0));
	vec3 col = vec3(0.0);
	float cover = 0.0;

	// Light over the whole picture, brightest at the enemy; never plain white.
	float flash = exp(-max(t - 0.05, 0.0) / 0.085);
	float ray = smoothstep(0.35, 0.8, fbm(way_out * 5.0 + floor(age * 24.0) * 0.6 + r * 0.5));
	vec3 fill = mix(mtnta.rgb * 1.2, vec3(1.0, 0.82, 0.92) * 2.6, clamp(exp(-r / 0.34) + 0.35 * ray, 0.0, 1.0));
	col += fill * flash;
	cover = max(cover, flash * (0.55 + 0.45 * exp(-r / 0.5) + 0.25 * ray));

	// The wave: a torn front that leaves the picture after a third of a second.
	float front = 0.08 + 3.4 * max(t - 0.03, 0.0) * exp(-t * 0.5);
	float edge = r - front * (0.88 + 0.24 * torn);
	float wave = exp(-pow(edge / 0.085, 2.0));
	float behind = smoothstep(0.0, -0.42, edge) * smoothstep(-0.9, -0.3, edge);
	float strength = smoothstep(0.55, 0.12, t) * smoothstep(0.02, 0.06, t);
	vec2 bend = normalize(rel + 0.0001) * wave * 0.07 * strength;
	vec3 seen = texture(screen, SCREEN_UV - vec2(bend.x / aspect, bend.y)).rgb;
	vec3 front_light = seen + mix(mtnta.rgb, vec3(1.0, 0.8, 0.95), wave * wave * 0.7) * (2.4 * wave);
	float wave_cover = wave * strength;
	col = mix(col, front_light, wave_cover * (1.0 - flash));
	cover = max(cover, wave_cover);
	col += violet.rgb * behind * strength * 0.5;
	cover = max(cover, behind * strength * 0.3);

	// Bolts from the enemy, a new set every few pictures.
	float set_ = floor(age * 15.0);
	float life = smoothstep(0.85, 0.3, t) * smoothstep(0.04, 0.09, t);
	for (int i = 0; i < 5; i++) {
		float fi = float(i);
		float way = hash1(fi * 3.0 + set_ * 1.7) * TAU;
		vec2 to = vec2(cos(way), sin(way) * 0.8) * (0.22 + 0.4 * hash1(fi + set_));
		vec2 b = bolt(rel, vec2(0.0), to, fi * 9.0 + set_ * 5.0, 0.12);
		float l = line(b.x, 0.0024 * (1.3 - b.y)) + 0.0;
		col += (mix(violet.rgb, vec3(1.0, 0.75, 1.0), 0.6) * l * 5.0 + violet.rgb * exp(-b.x / 0.016) * 0.7) * life;
		cover = max(cover, clamp(l + exp(-b.x / 0.016) * 0.5, 0.0, 1.0) * life);
	}

	// Black ribbons torn off the enemy: each flies out, hangs and falls, pink light on one edge.
	for (int i = 0; i < 7; i++) {
		float fi = float(i) + 3.0;
		vec2 fly = vec2(hash1(fi) * 1.5 - 0.62, -0.25 - 0.3 * hash1(fi + 9.0));
		vec2 at = place(source_at.x, source_at.y, aspect) + fly * (1.0 - exp(-t / 0.16)) * 0.7 + vec2(0.0, 0.62 * t * t);
		float long_ = 0.09 + 0.13 * hash1(fi + 17.0);
		vec2 q = p - at;
		float along = q.y / long_;
		float bow = (hash1(fi + 23.0) - 0.5) * 0.5 * q.y + 0.022 * sin(along * 3.2 + t * 6.0 + fi * 2.0);
		float wide = 0.011 * (0.5 + hash1(fi + 31.0)) * max(1.0 - along * along, 0.0);
		float side = q.x - bow;
		float shred = smoothstep(wide, wide * 0.7, abs(side)) * step(abs(along), 1.0) * smoothstep(0.03, 0.1, t) * smoothstep(0.92, 0.66, t);
		vec3 cloth = mix(vec3(0.012, 0.003, 0.015), magenta.rgb * 1.8, smoothstep(wide * 0.35, wide * 0.9, side));
		col = mix(col, cloth, shred);
		cover = max(cover, shred);
	}

	// The three pictures before it: the red line turns white and tears open toward the right (the arena goes dark:
	// welt_silhouette_plate).
	if (t < 0.0) {
		vec2 w = p - place(0.40, 0.17, aspect);
		float open = 0.10 + 0.22 * smoothstep(-0.07, 0.0, t);
		float across = w.y - w.x * 0.16;
		float wedge = smoothstep(open * w.x, open * w.x * 0.8 - 0.004, abs(across)) * smoothstep(0.0, 0.03, w.x);
		float glow = exp(-max(abs(across) - open * max(w.x, 0.0), 0.0) / 0.03) * smoothstep(-0.1, 0.1, w.x);
		col = vec3(1.0, 0.9, 0.96) * wedge * 4.0 + magenta.rgb * glow * 0.8;
		cover = max(wedge, glow * 0.7);
	}
	ALBEDO = col * gain;
	ALPHA = clamp(cover, 0.0, 1.0);
}
