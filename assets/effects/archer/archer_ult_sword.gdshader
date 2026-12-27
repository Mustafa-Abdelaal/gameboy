shader_type spatial;
// A sword being made in the air in Archer's ultimate: a silver blade with plate lines from the tip up to `made`, a bright
// blue seam there, and a violet-blue see-through wire frame from the seam to the hilt. `made` 1 = the whole sword.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_always, shadows_disabled, fog_disabled;

instance uniform float made : instance_index(0) = 1.0;
instance uniform float shown : instance_index(1) = 1.0;
uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform float tip = 1.5;      // where the blade ends and the grip starts on the model
uniform float grip = -0.18;
uniform vec3 dark_steel : source_color = vec3(0.24, 0.3, 0.4);
uniform vec3 light_steel : source_color = vec3(0.86, 0.94, 1.0);
uniform vec3 seam : source_color = vec3(0.25, 0.9, 1.0);
uniform vec3 wire_low : source_color = vec3(0.1, 0.4, 1.0);
uniform vec3 wire_high : source_color = vec3(0.32, 0.26, 0.95);
uniform float blue_light = 0.25;

varying vec3 at;

void vertex() {
	at = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float thin_line(float x, float wide) {
	float by = max(fwidth(x), 0.0001);
	float d = abs(fract(x + 0.5) - 0.5);
	return 1.0 - smoothstep(wide, wide + by * 1.5, d);
}

void fragment() {
	float from_tip = (tip - at.y) / (tip - grip);
	float side = at.z > 0.0 ? 1.0 : 0.0;
	vec2 plate = vec2(floor(at.y * 7.0 + side * 0.4), side);
	float edge = made * 1.08 + (hash(plate) - 0.5) * 0.1 * (1.0 - made);
	float paint_light = dot(texture(paint, UV).rgb, vec3(0.33));
	float facet = clamp(0.5 + 0.55 * dot(normalize(NORMAL), normalize(vec3(-0.5, 0.7, 0.35))), 0.0, 1.0);
	float wave = smoothstep(0.25, 0.75, facet);
	vec3 steel = mix(dark_steel, light_steel, wave) * (0.55 + 0.75 * paint_light);
	float gap = thin_line(at.y * 7.0 + side * 0.4, 0.012);
	steel = mix(steel, dark_steel * 0.5, gap * 0.7 * step(from_tip, 0.75));
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.0);
	steel += seam * (rim * 0.5 + blue_light * from_tip);
	float over = from_tip - edge;
	float glow = exp(-abs(over) / 0.035) * step(made, 0.99);
	float mesh_lines = max(max(thin_line(at.y * 9.0, 0.02), thin_line(at.z * 14.0, 0.02)), thin_line(at.y * 9.0 + at.z * 14.0, 0.02));
	vec3 wire = mix(wire_low, wire_high, smoothstep(0.0, 0.4, over)) * (0.75 + mesh_lines * 1.1);
	float solid = step(over, 0.0);
	ALBEDO = mix(wire, steel, solid) + seam * glow * 1.8;
	ALPHA = shown * mix(clamp(0.3 + mesh_lines * 0.55 + rim * 0.3 + glow, 0.0, 1.0), 1.0, solid);
}
