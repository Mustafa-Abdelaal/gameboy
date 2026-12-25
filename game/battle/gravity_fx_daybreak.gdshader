shader_type spatial;
// The light behind Mash's castle: a wide glow over the ground with shafts that stand up out of it. On an upright quad.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform vec4 color_core : source_color = vec4(0.80, 0.93, 1.0, 1.0);
uniform vec4 color_far : source_color = vec4(0.12, 0.30, 0.95, 1.0);
uniform vec4 color_gold : source_color = vec4(1.0, 0.80, 0.45, 1.0);
uniform float glow_intensity = 0.9;
uniform float shaft_intensity = 0.7;
uniform float gold_share = 0.25;
uniform float shaft_count = 26.0;
uniform float shaft_speed = 0.35;
uniform float flatness = 1.5;        // how much wider than high the glow is
uniform float nearer = 0.0;          // metres: tested as if it stood this much closer, so that the arena's own walls don't cut it

void vertex() {
	vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 closer = PROJECTION_MATRIX * vec4(seen.xyz * max(1.0 - nearer / length(seen.xyz), 0.05), 1.0);
	POSITION = PROJECTION_MATRIX * seen;
	POSITION.z = closer.z / closer.w * POSITION.w;
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 2.0, 1.0 - UV.y);   // x -1..1, y 0 at the ground
	float d = length(vec2(p.x, p.y * flatness));
	float glow = pow(clamp(1.0 - d, 0.0, 1.0), 2.2);
	float lean = p.x / (1.0 + p.y * 0.5);            // the shafts fan out a little
	float a = gfx_noise(vec2(lean * shaft_count, fx_age * shaft_speed * 3.0));
	float b = gfx_noise(vec2(lean * shaft_count * 2.7 + 9.0, fx_age * shaft_speed * 5.0));
	float shafts = smoothstep(0.45, 0.95, a * 0.65 + b * 0.35 + 0.12) * pow(clamp(1.0 - p.y, 0.0, 1.0), 1.4) * smoothstep(1.0, 0.35, abs(p.x));
	vec3 col = mix(color_far.rgb, color_core.rgb, glow) * glow * glow_intensity;
	col += mix(color_core.rgb, color_gold.rgb, gold_share * smoothstep(0.5, 0.8, b)) * shafts * shaft_intensity;
	ALBEDO = col * smoothstep(0.0, 0.02, UV.x) * smoothstep(1.0, 0.98, UV.x);
	ALPHA = clamp(fx_fade, 0.0, 1.0);
}
