shader_type spatial;
// Brush strokes of light sweeping round a centre (the rings round the gem in Mydei's hand): each stroke
// has a bright head and a tail that thins out and breaks up into bristles. Lies as the mesh lies.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform vec4 color_hot : source_color = vec4(1.0, 0.85, 0.5, 1.0);
uniform vec4 color_a : source_color = vec4(1.0, 0.4, 0.1, 1.0);
uniform vec4 color_b : source_color = vec4(0.8, 0.02, 0.02, 1.0);
uniform float intensity = 2.0;
// How many strokes, turns a second, and how much of the circle each one covers.
uniform int strokes = 2;
uniform float speed = 1.2;
uniform float sweep = 0.6;
// Shares of the half size: where the strokes run, how far apart, how wide, how wavy.
uniform float radius = 0.75;
uniform float radius_spread = 0.12;
uniform float width = 0.09;
uniform float wobble = 0.08;
// How early (share of the stroke) it breaks into bristles: 0 at once, 1 not before its end.
uniform float whole = 0.3;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x) / TAU + 0.5;
	vec3 sum = vec3(0.0);
	for (int i = 0; i < strokes; i++) {
		float k = float(i);
		float r1 = gfx_hash(vec2(k, 5.0));
		float back = fract(fx_age * speed * (0.8 + 0.4 * r1) + (k + 0.4 * r1) / float(strokes) - ang);
		float t = back / (sweep * (0.7 + 0.5 * gfx_hash(vec2(k, 9.0))));
		if (t >= 1.0) {
			continue;
		}
		float wave = gfx_ring_noise(vec2(ang * 5.0, k * 7.0 + fx_age * 0.8), 5.0) - 0.5;
		float middle = radius + (r1 - 0.5) * 2.0 * radius_spread + wave * wobble + t * 0.06;
		float wide = width * smoothstep(0.0, 0.1, t) * pow(1.0 - t, 0.6) + 0.004;
		float across = (r - middle) / wide;
		float body = 1.0 - smoothstep(0.45, 1.0, abs(across));
		float bristle = gfx_noise(vec2(across * 5.0 + k * 13.0, ang * 22.0)) * 0.65 + gfx_noise(vec2(across * 11.0, ang * 60.0 + k * 3.0)) * 0.35;
		float dry = smoothstep(whole, 1.0, t);
		body *= smoothstep(dry * 0.85 - 0.1, dry * 0.85 + 0.12, bristle);
		float hot = pow(1.0 - t, 2.5) * (1.0 - abs(across) * 0.7);
		vec3 tint = mix(mix(color_b.rgb, color_a.rgb, smoothstep(0.0, 0.7, 1.0 - t)), color_hot.rgb, clamp(hot, 0.0, 1.0));
		sum += tint * body + color_a.rgb * exp(-abs(r - middle) * 26.0) * 0.12 * (1.0 - t);
	}
	ALBEDO = sum * intensity;
	ALPHA = clamp(fx_fade, 0.0, 1.0) * (1.0 - smoothstep(0.94, 1.0, r));
}
