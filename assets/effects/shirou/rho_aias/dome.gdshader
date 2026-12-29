shader_type spatial;
// One of the filled round layers in front of the petals (dome.glb). Nearly nothing seen straight on; from the side a glowing disc with
// a thick, bright rim like a brush stroke.
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, shadows_disabled, fog_disabled;

uniform sampler2D paint : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 body_colour : source_color;
uniform vec3 edge_colour : source_color;
uniform float face_alpha;    // how much of it is there seen straight on
uniform float side_alpha;    // and seen from the side
uniform float rim_width;     // part of its radius
uniform float froth;         // 0 a clean rim .. 1 a broad torn band
uniform float order;         // 0 the largest .. 1 the smallest: they come out one a little after another
uniform float brightness;
// set by rho_aias.gd
uniform float unwind;
uniform float pulse;
uniform float broken;
uniform float age;

varying float side;

void vertex() {
	float grow = smoothstep(0.35 + 0.3 * order, 0.75 + 0.25 * order, unwind);
	vec3 axis = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	vec3 middle = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz);
	side = smoothstep(0.06, 0.45, 1.0 - abs(dot(axis, middle)));
	VERTEX.xy *= mix(0.2, 1.0, grow) * (1.0 + 0.4 * broken + 0.05 * sin(pulse * PI));
}

void fragment() {
	float r = UV.x;
	float shape = 1.0 - smoothstep(0.985, 1.0, r);
	float stroke = texture(paint, vec2(UV.y * 2.0 + order * 0.37 + age * 0.02, r * 0.8 + order * 0.6)).g;
	float cloud = texture(paint, vec2(UV.y * 2.0 - age * 0.03, r * 0.5 + order)).r;
	float wide = rim_width * (0.55 + 0.9 * stroke);
	float line = smoothstep(1.0 - wide, 1.0 - wide * 0.55, r) * (1.0 - smoothstep(0.985, 1.0, r));
	// the broad band: dense in its middle, eaten into specks on both sides
	float grain = texture(paint, vec2(UV.y * 5.0 + order, r * 1.6)).b * 0.6 + stroke * 0.4;
	float torn = smoothstep(0.0, 0.14, grain - abs(r - 0.94) / 0.075 * 0.9) * shape * froth;
	float rim = max(line, torn);
	float fill = 0.5 + 0.5 * cloud + 0.7 * smoothstep(0.55, 1.0, r);  // fuller towards the rim
	float alpha = clamp(mix(face_alpha, side_alpha, side) * fill, 0.0, 0.9) * shape;
	float rim_alpha = rim * (0.45 + 0.55 * stroke) * side;
	vec3 colour = mix(body_colour * (0.5 + 0.6 * smoothstep(0.25, 0.7, cloud)), edge_colour, smoothstep(0.8, 1.0, r) * 0.15);
	alpha = max(alpha, smoothstep(1.0 - wide * 3.0, 1.0, r) * 0.6 * side * shape);  // the rim glows inwards
	vec3 lit = mix(colour * alpha, mix(edge_colour, vec3(1.0), 0.4 * rim * stroke) * 2.0, rim_alpha);
	alpha = mix(alpha, 1.0, rim_alpha);
	float there = smoothstep(0.3 + 0.3 * order, 0.6 + 0.3 * order, unwind) * (1.0 - smoothstep(0.0, 0.6, broken));
	ALBEDO = lit * brightness * (1.0 + 0.4 * sin(pulse * PI)) * there;
	ALPHA = alpha * there;
	PREMUL_ALPHA_FACTOR = 1.0;
}
