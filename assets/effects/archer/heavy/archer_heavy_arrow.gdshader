shader_type spatial;
// The arrow in flight: a white-hot needle with a long cold tail (UV.y 0 = head, 1 = end of the tail) and torn edges.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "archer_heavy_shared.gdshaderinc"

uniform vec4 frost : source_color = vec4(0.16, 0.6, 1.0, 1.0);

void fragment() {
	float along = UV.y;
	float side = abs(UV.x - 0.5) * 2.0;
	float torn = fbm(vec2(UV.x * 7.0, along * 9.0 - age * 30.0));
	float wide = smoothstep(0.0, 0.05, along) * mix(0.42, 0.95, along);
	float body = smoothstep(wide, wide * 0.15, side + torn * 0.35 * along);
	float core = smoothstep(0.22, 0.02, side) * smoothstep(1.0, 0.1, along);
	float fade = smoothstep(1.0, 0.25, along);
	ALBEDO = frost.rgb * body * fade * 1.9 + vec3(3.4) * core;
}
