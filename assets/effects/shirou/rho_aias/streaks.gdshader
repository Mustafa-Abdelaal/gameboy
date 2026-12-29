shader_type spatial;
// The long thin rings that sweep round in front of the shield (streaks.glb), a few dry brush lines each.
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, shadows_disabled, fog_disabled;

uniform sampler2D paint : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 colour : source_color;
uniform vec3 far_colour : source_color;   // where a stroke runs out
uniform float brightness;
uniform float front_share;   // how much of them is seen straight on
uniform float speed;         // turns a second
// set by rho_aias.gd
uniform float unwind;
uniform float broken;
uniform float age;

varying float side;
varying float which;

void vertex() {
	which = COLOR.r;
	vec3 axis = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	vec3 middle = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz);
	side = smoothstep(0.06, 0.45, 1.0 - abs(dot(axis, middle)));
	float a = age * speed * TAU * (COLOR.g > 0.5 ? -1.6 : 1.0) * (0.7 + 0.6 * which);
	vec2 p = VERTEX.xy - UV2;
	VERTEX.xy = UV2 + vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a)) * (0.6 + 0.4 * unwind + 0.5 * broken);
}

void fragment() {
	float hair = texture(paint, vec2(UV.y * 0.7 + which, UV.x * 0.16 + which * 3.0)).g;
	float across = 1.0 - pow(abs(UV.x * 2.0 - 1.0), 2.0);
	float ends = smoothstep(0.0, 0.3, UV.y) * (1.0 - smoothstep(0.93, 1.0, UV.y));
	float line = smoothstep(0.42, 0.62, hair * (0.55 + 0.6 * across) * (0.5 + 0.6 * ends));
	float core = 1.0 - smoothstep(0.08, 0.2, abs(UV.x - 0.5 - 0.12 * sin(UV.y * 9.0)));
	float alpha = max(line * 0.8, core) * ends * mix(front_share, 1.0, side);
	alpha *= 1.0 - smoothstep(0.35, 0.9, fwidth(UV.x));  // seen edge-on it would break into dots
	alpha *= smoothstep(0.75, 1.0, unwind) * (1.0 - smoothstep(0.0, 0.4, broken));
	ALBEDO = mix(far_colour, colour, ends * ends) * brightness * alpha;
	ALPHA = alpha;
	PREMUL_ALPHA_FACTOR = 1.0;
}
