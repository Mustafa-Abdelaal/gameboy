shader_type spatial;
// The red line blows up on the enemy: magenta light fills the picture for a moment, then a wave of it runs from the
// enemy over the whole picture and bends what is behind it, bolts reach out, and dark shreds with pink edges fall.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

#include "welt_plate.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform vec4 magenta : source_color = vec4(1.0, 0.04, 0.5, 1.0);
uniform vec4 violet : source_color = vec4(0.5, 0.12, 1.0, 1.0);
uniform vec2 source_at = vec2(0.64, 0.5);
uniform float seconds = 1.0;

void fragment() {
	float aspect = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	vec2 p = vec2((SCREEN_UV.x - 0.5) * aspect, SCREEN_UV.y - 0.5);
	vec2 rel = p - place(source_at.x, source_at.y, aspect);
	float r = length(rel);
	float a = atan(rel.y, rel.x);
	float torn = fbm(vec2(a * 3.0, r * 2.0 - age * 2.0));
	vec3 col = vec3(0.0);
	float cover = 0.0;

	// Light over the whole picture, brightest at the enemy; never plain white.
	float flash = exp(-max(age - 0.05, 0.0) / 0.085);
	float ray = smoothstep(0.35, 0.8, fbm(vec2(a * 7.0, floor(age * 24.0) * 0.6 + r * 0.7)));
	vec3 fill = mix(magenta.rgb * 1.2, vec3(1.0, 0.82, 0.92) * 2.6, clamp(exp(-r / 0.34) + 0.35 * ray, 0.0, 1.0));
	col += fill * flash;
	cover = max(cover, flash * (0.55 + 0.45 * exp(-r / 0.5) + 0.25 * ray));

	// The wave: a torn front that leaves the picture after a third of a second.
	float front = 0.08 + 3.4 * max(age - 0.03, 0.0) * exp(-age * 0.5);
	float edge = r - front * (0.88 + 0.24 * torn);
	float wave = exp(-pow(edge / 0.05, 2.0));
	float behind = smoothstep(0.0, -0.42, edge) * smoothstep(-0.9, -0.3, edge);
	float strength = smoothstep(0.55, 0.12, age) * smoothstep(0.02, 0.06, age);
	vec2 bend = normalize(rel + 0.0001) * wave * 0.05 * strength;
	vec3 seen = texture(screen, SCREEN_UV - vec2(bend.x / aspect, bend.y)).rgb;
	vec3 front_light = seen + mix(magenta.rgb, vec3(1.0, 0.8, 0.95), wave * wave) * (1.6 * wave);
	float wave_cover = wave * strength;
	col = mix(col, front_light, wave_cover * (1.0 - flash));
	cover = max(cover, wave_cover);
	col += violet.rgb * behind * strength * 0.5;
	cover = max(cover, behind * strength * 0.3);

	// Bolts from the enemy, a new set every few pictures.
	float set_ = floor(age * 15.0);
	float life = smoothstep(0.85, 0.3, age) * smoothstep(0.04, 0.09, age);
	for (int i = 0; i < 5; i++) {
		float fi = float(i);
		float way = hash1(fi * 3.0 + set_ * 1.7) * TAU;
		vec2 to = vec2(cos(way), sin(way) * 0.8) * (0.22 + 0.4 * hash1(fi + set_));
		vec2 b = bolt(rel, vec2(0.0), to, fi * 9.0 + set_ * 5.0, 0.12);
		float l = line(b.x, 0.0024 * (1.3 - b.y)) + 0.0;
		col += (mix(violet.rgb, vec3(1.0, 0.75, 1.0), 0.6) * l * 5.0 + violet.rgb * exp(-b.x / 0.016) * 0.7) * life;
		cover = max(cover, clamp(l + exp(-b.x / 0.016) * 0.5, 0.0, 1.0) * life);
	}

	// Dark shreds falling, lit pink on one side.
	vec2 g = vec2(p.x * 6.0 + 0.4 * sin(age * 3.0 + p.y * 5.0), p.y * 3.4 - age * 1.7 - 1.7 * age * age);
	vec2 cell = floor(g);
	float pick = hash2(cell + 2.0);
	vec2 q = fract(g) - vec2(0.3 + 0.4 * hash2(cell + 4.0), 0.5);
	float lean = q.x + q.y * (pick - 0.5) * 1.4 + sin(q.y * 9.0 + age * 8.0 + pick * 9.0) * 0.05;
	float shred = smoothstep(0.075, 0.055, abs(lean)) * smoothstep(0.42, 0.3, abs(q.y)) * step(pick, 0.34);
	shred *= smoothstep(0.12, 0.25, age) * smoothstep(1.0, 0.7, age) * smoothstep(1.0, 0.45, r);
	vec3 cloth = mix(vec3(0.015, 0.004, 0.02), magenta.rgb * 1.5, smoothstep(0.02, 0.06, lean));
	col = mix(col, cloth, shred);
	cover = max(cover, shred);
	ALBEDO = col * gain;
	ALPHA = clamp(cover, 0.0, 1.0);
}
