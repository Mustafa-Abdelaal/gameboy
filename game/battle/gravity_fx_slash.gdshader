shader_type spatial;
// Added light on a quad: 0 a crescent wave of light whose edge leads toward the quad's +Y, streaks
// trailing behind it; 1 radial speed lines toward the middle (the impact frame).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform int kind = 0;
uniform vec4 color_a : source_color = vec4(1.0, 0.97, 0.85, 1.0);
uniform vec4 color_b : source_color = vec4(1.0, 0.68, 0.18, 1.0);
uniform vec4 color_c : source_color = vec4(0.2, 0.5, 1.0, 1.0);
uniform float intensity = 2.5;
// 0: how far the hollow sits behind the edge. 1: radius the lines stop at.
uniform float depth = 0.32;
uniform float detail = 40.0;
uniform float speed = 3.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p.y = -p.y;
	float r = length(p);
	float a = 0.0;
	float hot = 0.0;
	if (kind == 0) {
		float outer = 1.0 - smoothstep(0.9, 0.93, r);
		float back = length(p - vec2(0.0, -depth)) - 0.9;
		float thick = max(depth + 0.02, 0.05);
		float body = outer * smoothstep(-0.02, 0.04, back);
		float edge = body * exp(-abs(r - 0.89) * 28.0);
		float grain = gfx_noise(vec2(p.x * detail * 0.5, p.y * 3.0 + fx_age * speed));
		float fill = body * clamp(back / thick, 0.0, 1.0) * (0.35 + grain);
		float trail = pow(grain, 3.0) * clamp(1.0 + back * 2.2, 0.0, 1.0) * (1.0 - body) * outer * 0.9;
		float tips = 1.0 - smoothstep(0.55, 0.92, abs(p.x));
		a = (fill * 0.75 + edge * 1.4 + trail) * tips;
		hot = edge + pow(fill, 3.0) * 0.5;
	} else {
		float ang = atan(p.y, p.x) / TAU + 0.5;
		float n = gfx_ring_noise(vec2(ang * detail, floor(fx_age * speed * 8.0)), detail);
		float n2 = gfx_ring_noise(vec2(ang * detail * 3.0, floor(fx_age * speed * 8.0) + 5.0), detail * 3.0);
		float line = pow(n * 0.6 + n2 * 0.4, 5.0) * 4.0;
		a = line * smoothstep(depth, depth + 0.6, r + (n - 0.5) * 0.3);
		hot = line * smoothstep(0.6, 1.2, r);
	}
	vec3 col = mix(color_c.rgb, color_b.rgb, clamp(a, 0.0, 1.0));
	col = mix(col, color_a.rgb, clamp(hot, 0.0, 1.0));
	ALBEDO = col * intensity;
	ALPHA = clamp(a * fx_fade, 0.0, 1.0);
}
