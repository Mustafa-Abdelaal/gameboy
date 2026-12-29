shader_type spatial;
render_mode unshaded, fog_disabled, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// A crown of dust that shoots up and outward, drawn as in the anime. On a square of 2 x 1 (x -1 to 1, y 0 to 1), its foot at the node.

#include "drawn.gdshaderinc"

uniform vec4 light_tone : source_color = vec4(0.66, 0.66, 0.65, 1.0);
uniform vec4 shade_tone : source_color = vec4(0.45, 0.45, 0.46, 1.0);
uniform vec4 crumb_tone : source_color = vec4(0.16, 0.16, 0.17, 1.0);
instance uniform float seed = 0.0;
instance uniform float age = 0.0;      // seconds since it burst

void fragment() {
	vec2 at = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y) * vec2(1.25, 1.25);
	vec3 drawn = d_crown(at, age, seed * 97.0);
	ALBEDO = mix(mix(shade_tone.rgb, light_tone.rgb, drawn.x), crumb_tone.rgb, drawn.z);
	ALPHA = drawn.y;
}
