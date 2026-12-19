shader_type spatial;
// The floor under the dusk sky: dark glass catching the glow, ruled with thin turning circles.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform vec4 color_floor : source_color = vec4(0.06, 0.018, 0.07, 1.0);
uniform vec4 color_glow : source_color = vec4(0.5, 0.14, 0.1, 1.0);
uniform vec4 color_line : source_color = vec4(1.0, 0.62, 0.25, 1.0);
uniform float line_intensity = 0.9;
uniform float rings = 9.0;
uniform float spin = 0.015;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x) / TAU + 0.5;
	float fw = fwidth(r * rings) + 0.001;
	float circle = 1.0 - smoothstep(0.012, 0.012 + fw, abs(fract(r * rings) - 0.5));
	float idx = floor(r * rings);
	float turn = fract(ang + fx_age * spin * (mod(idx, 2.0) * 2.0 - 1.0) * 3.0 + gfx_hash(vec2(idx, 3.0)));
	float arc = step(turn, 0.35 + gfx_hash(vec2(idx, 9.0)) * 0.55);
	float tick = step(0.94, fract((ang - fx_age * spin) * 72.0)) * step(abs(r - 0.33), 0.018);
	float line = (circle * arc + tick) * (1.0 - smoothstep(0.25, 0.75, r)) * step(0.06, r);
	float n = gfx_noise(p * 14.0 + fx_age * 0.2) * 0.6 + gfx_noise(p * 37.0) * 0.4;
	vec3 col = mix(color_floor.rgb, color_glow.rgb, pow(clamp(1.0 - r * 1.7, 0.0, 1.0), 2.0) * (0.6 + n * 0.5));
	col = mix(col, color_glow.rgb * 0.8, smoothstep(0.55, 0.95, r));
	col += color_line.rgb * line * line_intensity;
	ALBEDO = col;
	ALPHA = clamp((1.0 - smoothstep(0.93, 1.0, r)) * fx_fade * color_floor.a, 0.0, 1.0);
}
