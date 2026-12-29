shader_type spatial;
// A sword being made in the air in Archer's ultimate: a painted steel blade from the tip up to `made`, a bright
// blue seam there, and a violet-blue see-through wire frame from the seam to the hilt. `made` 1 = the whole sword.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_always, shadows_disabled, fog_disabled;

instance uniform float made : instance_index(0) = 1.0;
instance uniform float shown : instance_index(1) = 1.0;
uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform float tip = 1.5;      // where the blade ends and the grip starts on the model
uniform float grip = -0.18;
uniform vec3 dark_steel : source_color = vec3(0.3, 0.38, 0.52);
uniform vec3 light_steel : source_color = vec3(0.9, 0.96, 1.0);
uniform vec3 seam : source_color = vec3(0.25, 0.9, 1.0);
uniform vec3 wire_low : source_color = vec3(0.1, 0.4, 1.0);
uniform vec3 wire_high : source_color = vec3(0.32, 0.26, 0.95);
uniform float blue_light = 0.25;
uniform float contrast = 1.5;
uniform float shine = 2.6;     // the bright ridge
uniform float outline = 2.2;   // the cyan light along the edges
uniform float engraving = 0.7;
uniform float edge_light = 0.0;  // the glow that runs along both cutting edges of the blade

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
	vec3 painted = texture(paint, UV).rgb;
	float level = dot(painted, vec3(0.33));
	vec3 n = normalize(NORMAL);
	// The steel is as dark or bright as the way each ground face of the blade looks, with one hard bright ridge.
	float facet = 0.5 + 0.5 * dot(n, normalize(vec3(-0.5, 0.7, 0.35)));
	vec3 steel = painted * mix(dark_steel, light_steel, smoothstep(0.4, 0.62, facet)) * contrast;
	float mirror = pow(max(dot(reflect(-VIEW, n), normalize(vec3(-0.35, 0.8, 0.45))), 0.0), 14.0);
	steel += light_steel * mirror * shine * smoothstep(0.1, 0.6, level);
	// Fine engraved lines along the blade, lit from inside while the sword is new.
	float engraved = thin_line(at.y * 2.3 + abs(at.z) * 5.0, 0.012) * smoothstep(0.02, 0.05, abs(at.z)) * step(0.0, at.y);
	float rim = pow(1.0 - abs(dot(n, VIEW)), 3.0);
	steel += seam * (rim * outline + blue_light * from_tip * 0.6 + engraved * engraving);
	steel += seam * edge_light * smoothstep(0.03, 0.065, abs(at.z)) * step(0.0, at.y);
	float over = from_tip - edge;
	float glow = exp(-abs(over) / 0.04) * step(made, 0.99);
	float mesh_lines = max(thin_line(at.y * 9.0, 0.015), thin_line(at.z * 14.0, 0.015));
	vec3 wire = mix(wire_low, wire_high, smoothstep(0.0, 0.4, over)) * (0.6 + mesh_lines * 0.9 + level);
	float solid = step(over, 0.0);
	ALBEDO = mix(wire, steel, solid) + seam * glow * 4.0;
	ALPHA = shown * mix(clamp(0.6 + mesh_lines * 0.3 + rim * 0.4 + glow, 0.0, 1.0), 1.0, solid);
}
