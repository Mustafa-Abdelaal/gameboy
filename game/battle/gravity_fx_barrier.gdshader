shader_type spatial;
// Mash's barrier: a thin curved sheet of light that spreads from where her shield struck. In its middle turns a great
// round sign (rings, marks and a six-armed snowflake), round it lie faint six-sided cells; the rim and the lines are
// bright, the space between them stays clear so that the heroes can be seen through it.
// The mesh carries UV = metres to the side and up (tools/fx/make_mash_wall_meshes.gd).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform vec4 color_line : source_color = vec4(0.72, 0.90, 1.0, 1.0);
uniform vec4 color_body : source_color = vec4(0.42, 0.68, 1.0, 1.0);
uniform vec4 color_gold : source_color = vec4(1.0, 0.80, 0.45, 1.0);
uniform float line_intensity = 1.5;
uniform float body_intensity = 0.16;
uniform float cell_intensity = 0.25;
uniform float rim_intensity = 1.6;
uniform float foot_intensity = 1.6;
uniform float front_intensity = 3.0;
uniform vec2 sign_at = vec2(0.0, 3.0);           // metres
uniform float sign_radius = 2.9;
uniform float sign_turn = 0.05;                  // turns a second
uniform float outside_clear = 0.3;               // seen from the enemies' side: how much of the light is left in front of the heroes
uniform float hero_height = 2.0;
uniform float half_width = 7.8;
uniform float wall_height = 3.6;                 // of the wall beside the sign
uniform float cell_size = 0.62;
// Seconds.
uniform float spread_time = 0.45;
uniform float sign_time = 0.55;                  // how long the sign takes to draw itself
uniform float shimmer_speed = 1.6;

float line_at(float d, float width) {
	float aa = fwidth(d) + 0.0001;
	return 1.0 - smoothstep(width, width + max(aa, 0.012), abs(d));
}

float soft(float d, float width) {
	return exp(-abs(d) / width);
}

// Distance to the edge of the six-sided cell p lies in (0 on the edge), and the cell's number.
vec2 cells(vec2 p) {
	const vec2 s = vec2(1.0, 1.7320508);
	vec4 c = floor(vec4(p, p - vec2(0.5, 1.0)) / s.xyxy) + 0.5;
	vec4 h = vec4(p - c.xy * s, p - (c.zw + 0.5) * s);
	bool first = dot(h.xy, h.xy) < dot(h.zw, h.zw);
	vec2 q = abs(first ? h.xy : h.zw);
	vec2 id = first ? c.xy : c.zw + 0.5;
	return vec2(0.5 - max(dot(q, s * 0.5), q.x), gfx_hash(id + 3.7));
}

// One arm of the snowflake, folded six times: x along the arm, y beside it.
float snowflake(vec2 p, float grown) {
	float a = atan(p.y, p.x);
	float r = length(p);
	float part = PI / 3.0;
	a = abs(mod(a + part * 0.5, part) - part * 0.5);
	vec2 q = vec2(cos(a), sin(a)) * r;
	float reach = grown;
	float on = step(q.x, reach);
	float d = q.y;
	float line = line_at(d, 0.016) * on * step(q.x, 0.98);
	for (int i = 0; i < 3; i++) {
		float from = 0.34 + 0.2 * float(i);
		float longest = 0.24 - 0.05 * float(i);
		vec2 b = q - vec2(from, 0.0);
		float along = b.x * 0.5 + b.y * 0.8660254;
		float beside = -b.x * 0.8660254 + b.y * 0.5;
		line = max(line, line_at(beside, 0.013) * step(0.0, along) * step(along, longest) * on);
	}
	line = max(line, line_at(q.x * 0.9659 + q.y * 0.2588 - 0.24, 0.014) * on);
	return line;
}

void fragment() {
	vec2 p = UV;
	float open = 1.0 - pow(1.0 - clamp(fx_age / spread_time, 0.0, 1.0), 2.5);
	float drawn = clamp((fx_age - spread_time * 0.35) / sign_time, 0.0, 1.0);

	// The outline: a long low wall with rounded ends, and the round sign standing over it.
	vec2 c = p - sign_at;
	float r = length(c);
	float ends = half_width - abs(p.x);
	float top = wall_height * (1.0 - 0.45 * pow(abs(p.x) / half_width, 2.0));
	float wall = min(ends, top - p.y);
	float edge = max(wall, sign_radius - r);         // metres inside, below 0 = outside
	float inside = smoothstep(-0.01, 0.03, edge);

	// It spreads out from the shield's foot, a bright front ahead of it.
	float away = length(vec2(p.x, p.y * 1.25));
	float reach = open * (half_width + 1.5);
	float shown = smoothstep(reach, reach - 0.7, away);
	float front = exp(-abs(away - reach + 0.25) * 3.5) * (1.0 - open * open);

	float u = r / sign_radius;
	float in_sign = smoothstep(1.0, 0.985, u);
	float t = fx_age * sign_turn * TAU;
	vec2 cr = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t))) * c / sign_radius;
	vec2 cl = mat2(vec2(cos(t), -sin(t)), vec2(sin(t), cos(t))) * c / sign_radius;
	float ang = atan(cr.y, cr.x);
	float draw_ring = smoothstep(0.0, 0.02, drawn * 1.05 - abs(ang) / PI);

	float lines = 0.0;
	lines += line_at(u - 0.985, 0.010) * 1.4 + line_at(u - 0.93, 0.004);
	lines += line_at(u - 0.80, 0.006) + line_at(u - 0.775, 0.003) + line_at(u - 0.34, 0.004);
	// Marks between the two outer rings: long and short strokes, like letters.
	float slot = (ang / TAU + 0.5) * 48.0;
	float cell = floor(slot);
	float f = fract(slot);
	float tall = 0.35 + 0.65 * gfx_hash(vec2(cell, 4.0));
	float band = step(0.82, u) * step(u, 0.82 + 0.09 * tall);
	float stroke = max(smoothstep(0.18, 0.12, abs(f - 0.3)), smoothstep(0.12, 0.06, abs(f - 0.72)) * step(0.4, gfx_hash(vec2(cell, 9.0))));
	lines += band * stroke * 0.85;
	lines *= draw_ring;
	// Two turned triangles make the star the snowflake sits in.
	float a6 = mod(atan(cl.y, cl.x) + PI, TAU / 3.0) - PI / 3.0;
	float tri1 = cos(a6) * u - 0.385;
	float a7 = mod(atan(cl.y, cl.x), TAU / 3.0) - PI / 3.0;
	float tri2 = cos(a7) * u - 0.385;
	lines += (line_at(tri1, 0.004) + line_at(tri2, 0.004)) * step(u, 0.775) * 0.5 * smoothstep(0.4, 0.8, drawn);
	float flake = snowflake(cr * 1.32, smoothstep(0.2, 1.0, drawn)) * step(u, 0.77);

	// The cells of the wall, each lighting up a little in turn.
	vec2 h = cells(p / cell_size);
	float beat = 0.5 + 0.5 * sin(fx_age * 5.0 + h.y * TAU);
	float cell_line = 1.0 - smoothstep(0.02, 0.02 + fwidth(h.x) + 0.02, h.x);
	float cells_on = (cell_line * 0.8 + 0.22 * beat * h.y) * (1.0 - in_sign) * smoothstep(wall_height, 0.0, p.y * 0.8);

	float shimmer = gfx_noise(vec2(p.x * 0.9, p.y * 0.5 - fx_age * shimmer_speed));
	float curtain = gfx_noise(vec2(p.x * 3.1, p.y * 0.18 - fx_age * shimmer_speed * 0.6));
	vec3 col = color_body.rgb * body_intensity * (0.5 + shimmer * 0.7 + curtain * 0.8);
	col += color_line.rgb * cells_on * cell_intensity;
	col += color_line.rgb * lines * line_intensity;
	col += mix(color_line.rgb, color_gold.rgb, 0.25) * flake * line_intensity * 1.15;
	col += color_body.rgb * soft(u - 0.985, 0.045) * in_sign * line_intensity * 0.6 * drawn;
	float rim_wall = soft(wall, 0.05) * step(0.0, wall) * (1.0 - in_sign);
	col += color_line.rgb * rim_wall * rim_intensity * 0.6;
	col += mix(color_line.rgb, color_body.rgb, 0.35) * exp(-p.y * 3.2) * foot_intensity * smoothstep(0.0, 1.5, ends);
	if (FRONT_FACING) {
		col *= mix(outside_clear, 1.0, smoothstep(hero_height - 0.5, hero_height + 0.5, p.y));
	}
	col *= inside * shown;
	col += color_line.rgb * front * front_intensity * inside;

	// Edge on it would turn into a bright line: thin it out there.
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = col * smoothstep(0.02, 0.3, facing);
	ALPHA = clamp(fx_fade, 0.0, 1.0);
}
