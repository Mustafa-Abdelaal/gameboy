shader_type spatial;
// One of the see-through round layers in front of the petals (dome.glb): almost nothing from the front, rims and ripples from the side.
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec3 body_colour : source_color;
uniform vec3 edge_colour : source_color;
uniform float face_alpha;    // how much of it is there seen straight on
uniform float side_alpha;    // and seen from the side
uniform float order;         // 0 the largest .. 1 the smallest: they come out one a little after another
uniform float brightness;
// set by rho_aias.gd
uniform float unwind;
uniform float pulse;
uniform float broken;
uniform float age;

varying vec3 axis;

void vertex() {
	float grow = smoothstep(0.35 + 0.3 * order, 0.75 + 0.25 * order, unwind);
	axis = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	VERTEX.xy *= mix(0.2, 1.0, grow) * (1.0 + 0.4 * broken + 0.05 * sin(pulse * PI));
}

void fragment() {
	float side = smoothstep(0.08, 0.75, 1.0 - abs(dot(axis, VIEW)));
	float rim = smoothstep(0.93, 0.975, UV.x) * (1.0 - smoothstep(0.992, 1.0, UV.x));
	float inner = smoothstep(0.8, 1.0, UV.x);
	float wobble = 0.025 * sin(UV.y * TAU * 5.0 + age * 3.0 + order * 9.0);
	float ripple = pow(0.5 + 0.5 * sin((UV.x + wobble) * 26.0 - age * 4.0), 12.0) * smoothstep(0.25, 0.9, UV.x);
	float alpha = mix(face_alpha, side_alpha, side) * (0.45 + 1.4 * inner * inner * side + 0.8 * ripple) + rim * mix(face_alpha * 0.4, 0.9, side);
	ALBEDO = mix(body_colour, edge_colour, clamp(rim + ripple * 0.6 + inner * 0.3, 0.0, 1.0)) * brightness * (1.0 + 0.5 * rim);
	ALPHA = clamp(alpha, 0.0, 0.92) * smoothstep(0.3 + 0.3 * order, 0.6 + 0.3 * order, unwind) * (1.0 - smoothstep(0.0, 0.6, broken));
}
