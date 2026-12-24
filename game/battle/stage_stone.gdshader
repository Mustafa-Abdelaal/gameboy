shader_type spatial;
// Stones, walls and pillars of a stage: the mesh's painted colours, a stone texture laid on from three sides,
// and a soft two-step light so a shaded side is a cool colour, never black.
render_mode specular_disabled, cull_back;

uniform sampler2D stone_map : repeat_enable, filter_linear_mipmap;
uniform float stone_metres = 3.0;
uniform float stone_strength = 1.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 shade_color : source_color = vec3(0.3, 0.27, 0.42);
uniform float edge_low = 0.0;    // where the light side begins, as a turn toward the light
uniform float edge_high = 0.3;

varying vec3 at;
varying vec3 facing;
varying vec3 paint;

void vertex() {
	at = VERTEX;
	facing = NORMAL;
	paint = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec3 w = pow(abs(facing), vec3(6.0));
	w /= w.x + w.y + w.z;
	vec3 p = at / stone_metres;
	float stone = texture(stone_map, p.zy).r * w.x + texture(stone_map, p.xz).r * w.y + texture(stone_map, p.xy).r * w.z;
	// max(): on the edge of a thin triangle the smoothed colour can fall below zero, and the glow makes a white ball of that.
	ALBEDO = max(paint, vec3(0.0)) * tint * max(1.0 + (stone - 0.5) * 2.0 * stone_strength, 0.0);
	ROUGHNESS = 1.0;
}

void light() {
	float turn = dot(NORMAL, LIGHT);
	float lit = (0.75 * smoothstep(edge_low, edge_high, turn) + 0.25 * clamp(turn, 0.0, 1.0)) * ATTENUATION;
	DIFFUSE_LIGHT += (LIGHT_IS_DIRECTIONAL ? mix(shade_color, vec3(1.0), lit) : vec3(lit)) * LIGHT_COLOR / PI;
}
