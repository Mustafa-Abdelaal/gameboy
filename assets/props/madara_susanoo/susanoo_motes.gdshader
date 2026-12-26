shader_type spatial;
// Sparks that leave the skin where it burns away. Each little square waits on the skin (hidden), and when the burning
// height passes it, it rises and shrinks. Driven by `dissolve` alone, so it is the same every time.
// COLOR.rg = the corner, COLOR.b = its own number.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled, blend_mix;
#include "susanoo_common.gdshaderinc"

uniform vec3 mote_color : source_color = vec3(0.55, 0.86, 1.0);
uniform float glow = 1.9;
uniform float size = 0.16;
uniform float rise = 4.5;

varying vec2 corner;
varying float shown;

void vertex() {
	corner = COLOR.rg * 2.0 - 1.0;
	float own = COLOR.b;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float up = clamp((world.y - floor_y) / full_height, 0.0, 1.0);
	float age = (going() * 1.02 - up * 0.86 - 0.07) / (0.10 + 0.16 * own);
	shown = age > 0.0 && age < 1.0 && build >= 1.0 ? 1.0 - age : 0.0;
	float a = clamp(age, 0.0, 1.0);
	world.y += a * rise * (0.5 + own * 0.7);
	world.xz += vec2(sin(own * 41.0 + a * 4.0), cos(own * 67.0 + a * 3.0)) * a * 1.1;
	vec4 view = VIEW_MATRIX * vec4(world, 1.0);
	view.xy += corner * size * (0.4 + own) * shown;
	POSITION = PROJECTION_MATRIX * view;
}

void fragment() {
	float d = length(corner);
	ALBEDO = mote_color * glow;
	ALPHA = (1.0 - smoothstep(0.35, 1.0, d)) * step(0.001, shown) * min(1.0, shown * 2.5);
}
