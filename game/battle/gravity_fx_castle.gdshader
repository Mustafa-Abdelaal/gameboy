shader_type spatial;
// Mash's castle of light: white stone that rises out of the ground part by part, still glowing from it, stands a
// little see-through with light running up it, and burns away from the top into sparks.
// The mesh carries (tools/fx/make_mash_wall_meshes.gd): UV metres along the face, UV2 (when the part rises 0..1, its
// height), COLOR.r material (0 stone, .25 trim, .5 roof, .75 gold, 1 window), COLOR.g corner shadow, COLOR.b part number.
render_mode unshaded, blend_mix, depth_draw_always, cull_disabled, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform vec4 stone_light : source_color = vec4(0.93, 0.97, 1.0, 1.0);
uniform vec4 stone_mid : source_color = vec4(0.79, 0.87, 0.99, 1.0);
uniform vec4 stone_dark : source_color = vec4(0.50, 0.62, 0.88, 1.0);
uniform vec4 roof_light : source_color = vec4(0.55, 0.74, 1.0, 1.0);
uniform vec4 roof_dark : source_color = vec4(0.16, 0.27, 0.62, 1.0);
uniform vec4 gold : source_color = vec4(1.0, 0.80, 0.42, 1.0);
uniform vec4 window : source_color = vec4(1.0, 0.90, 0.66, 1.0);
uniform vec4 glow : source_color = vec4(0.66, 0.86, 1.0, 1.0);
uniform vec3 sun_from = vec3(0.55, 0.5, 0.67);   // in the castle's own space, +z = the way she faces
uniform float brightness = 1.0;
uniform float gold_intensity = 1.4;
uniform float window_intensity = 2.2;
uniform float rim_intensity = 0.7;
uniform float flow_intensity = 0.35;             // the light that runs up the walls
uniform float flow_speed = 3.0;
uniform float hot_intensity = 2.4;               // how bright a part is while it rises
uniform float foot_intensity = 1.2;
uniform float edge_intensity = 2.0;              // the burning edge while it goes
uniform float opacity = 0.94;
uniform float brick_width = 0.95;
uniform float brick_height = 0.42;
uniform float brick_strength = 0.16;
// Seconds.
uniform float spread_time = 0.4;                 // between the first part and the last
uniform float rise_time = 0.45;
uniform float cool_time = 0.4;
uniform float gone_from = 1.0;                   // when it starts to burn away, from the top
uniform float gone_time = 0.4;
uniform float top = 20.0;                        // metres, the highest point

varying vec3 own_normal;
varying float own_y;
varying float heat;
varying float up_share;

void vertex() {
	float t = fx_age - UV2.x * spread_time;
	float u = clamp(t / rise_time, 0.0, 1.0);
	float k = 1.0 - pow(1.0 - u, 3.0);
	VERTEX.y -= (1.0 - k) * (UV2.y + 1.5);
	own_y = VERTEX.y;
	own_normal = NORMAL;
	heat = 1.0 - smoothstep(rise_time * 0.5, rise_time + cool_time, t);
	up_share = VERTEX.y / top;
}

float bricks(vec2 p) {
	float row = floor(p.y / brick_height);
	vec2 q = vec2(p.x / brick_width + 0.5 * mod(row, 2.0), p.y / brick_height);
	vec2 cell = floor(q);
	vec2 f = fract(q);
	vec2 aa = fwidth(vec2(p.x / brick_width, p.y / brick_height)) + 0.0001;
	vec2 gap = vec2(0.03, 0.07);
	vec2 line = smoothstep(gap + aa, gap, min(f, 1.0 - f));
	float far = clamp(1.0 - max(aa.x, aa.y) * 1.6, 0.0, 1.0);  // too small to see: one even tone
	return (max(line.x, line.y) + (gfx_hash(cell) - 0.5) * 0.7) * far;
}

void fragment() {
	if (own_y < 0.0) {
		discard;
	}
	vec3 n = normalize(own_normal);
	float lit = dot(n, normalize(sun_from));
	float tone = COLOR.r;
	bool is_stone = tone < 0.37;
	bool is_roof = tone > 0.37 && tone < 0.62;
	bool is_gold = tone > 0.62 && tone < 0.87;

	// Painted shading: three clear tones, soft only at their edges.
	float bright = smoothstep(0.38, 0.52, lit);
	float dark = 1.0 - smoothstep(-0.12, 0.06, lit);
	vec3 col = mix(stone_mid.rgb, stone_light.rgb, bright);
	col = mix(col, stone_dark.rgb, dark);
	if (is_stone) {
		if (tone < 0.12) {
			col *= 1.0 - bricks(UV) * brick_strength;
		} else {
			col = mix(col, stone_light.rgb, 0.45 * (1.0 - dark));
		}
		col = mix(col, stone_dark.rgb, COLOR.g * COLOR.g * 0.25);
	} else if (is_roof) {
		float rib = smoothstep(0.75, 1.0, abs(sin(UV.x * 9.0)));
		float tile = smoothstep(0.8, 1.0, fract(UV.y * 2.4));
		col = mix(roof_dark.rgb, roof_light.rgb, smoothstep(-0.2, 0.75, lit));
		col *= 1.0 - 0.18 * max(rib, tile);
	} else if (is_gold) {
		col = gold.rgb * gold_intensity * mix(0.6, 1.0, bright);
	} else {
		col = window.rgb * window_intensity * mix(0.75, 1.1, clamp(UV.y * 0.3, 0.0, 1.0));
	}
	col *= brightness;

	// Light: on the outline, running up the walls, and at the foot.
	float rim = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 3.0);
	col += glow.rgb * rim * rim_intensity;
	float flow = gfx_noise(vec2(UV.x * 1.3 + COLOR.b * 31.0, own_y * 0.45 - fx_age * flow_speed));
	col += glow.rgb * smoothstep(0.62, 0.95, flow) * flow_intensity;
	col += glow.rgb * exp(-own_y * 1.1) * foot_intensity;
	col += glow.rgb * heat * hot_intensity * (0.35 + 0.65 * exp(-max(own_y, 0.0) * 0.22));

	// Going: eaten from the top down, the edge of what is left burns white.
	float g = clamp((fx_age - gone_from) / gone_time, 0.0, 1.0);
	float grain = gfx_noise(vec2(UV.x * 1.6 + COLOR.b * 17.0, UV.y * 1.6)) * 0.4 + gfx_noise(vec2(UV.x * 9.0, UV.y * 6.0 + COLOR.b * 9.0)) * 0.6;
	float left = (1.0 - up_share) * 0.55 + grain * 0.45 - g * 1.12 + 0.06;
	if (g > 0.0) {
		if (left < 0.0) {
			discard;
		}
		col += glow.rgb * (1.0 - smoothstep(0.0, 0.07, left)) * edge_intensity;
		col += glow.rgb * g * 0.15;
	}
	ALBEDO = col;
	ALPHA = clamp(opacity * fx_fade * (1.0 - smoothstep(0.25, 0.95, g)), 0.0, 1.0);   // and melts while it burns
}
