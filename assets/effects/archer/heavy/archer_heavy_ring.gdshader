shader_type spatial;
// Rings of pressed air the arrow leaves behind: each stays where it was made while the arrow goes on, grows and goes out.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "archer_heavy_shared.gdshaderinc"

uniform vec4 frost : source_color = vec4(0.2, 0.68, 1.0, 1.0);
uniform float period = 0.3;
uniform float speed = 22.0; // the arrow's, metres a second
instance uniform float turn = 0.0; // 0..1, where in its life this ring starts

varying float life;

void vertex() {
	life = fract(age / period + turn);
	VERTEX.xy *= mix(0.25, 2.6, sqrt(life));
	VERTEX.z -= life * period * speed;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float d = (r - 0.86) / mix(0.1, 0.03, life);
	float broken = 0.35 + 0.65 * smoothstep(0.3, 0.6, noise2(p * 3.0 + turn * 20.0));
	ALBEDO = frost.rgb * exp(-d * d) * broken * (1.0 - life) * 2.2;
}
