shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// One puff of toon steam along +Y: shoots out, then is eaten away from the root. `burst` is its life (0 to 1).
// Two flat tones, no see-through edge.

#include "res://game/battle/prop_fx/prop_shape.gdshaderinc"

uniform vec3 lit = vec3(2.2, 2.1, 2.0);
uniform vec3 shade = vec3(0.75, 0.66, 0.7);
uniform vec3 light_from = vec3(-0.5, 0.75, 0.45);
uniform float shade_until = 0.1;
uniform sampler2D holes : filter_linear_mipmap, repeat_enable;
uniform vec2 hole_repeat = vec2(1.0, 0.6);
uniform float holes_from = 0.45;         // the share of its life at which it starts to break up
uniform float widens = 0.55;

varying float along;

void vertex() {
	along = VERTEX.y;
	float out_now = 1.0 - pow(1.0 - burst, 3.0);
	float left = 1.0 - smoothstep(holes_from, 1.0, burst) * (1.0 - along * 0.6);  // the root thins out first
	VERTEX.xz *= mix(0.4, 0.4 + widens, out_now) * left;
	VERTEX.y *= out_now;
}

void fragment() {
	if (burst <= 0.0 || burst >= 1.0 || faded(FRAGCOORD.xy)) {
		discard;
	}
	float gone = clamp((burst - holes_from) / (1.0 - holes_from), 0.0, 1.0);
	float noise = texture(holes, UV * hole_repeat - vec2(0.0, burst * 0.5)).r;
	if (noise * 0.6 + along * 0.4 < gone) {
		discard;
	}
	vec3 n = normalize(NORMAL) * (FRONT_FACING ? 1.0 : -1.0);
	ALBEDO = mix(shade, lit, cut(shade_until, dot(n, normalize(light_from))));
}
