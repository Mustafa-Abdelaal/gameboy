// A weapon made of magic (TracedWeapons), lit in two tones like the bodies. It is whole up to `filled` (0 the low end, 1 the
// tip); the last bit before that glows. After the filling this is simply the weapon's own look, so nothing jumps.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

instance uniform float filled = 1.0;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, hint_default_white;
uniform vec3 edge_color : source_color = vec3(1.0);
uniform float edge_energy = 1.0;
uniform float edge_length = 0.1; // metres
uniform float low_end = 0.0;     // metres along the weapon
uniform float high_end = 1.0;
uniform vec3 shade_color : source_color = vec3(0.45, 0.45, 0.62);

varying float along;

void vertex() {
	along = VERTEX.y;
}

void fragment() {
	float front = mix(low_end, high_end + edge_length * 1.4, filled) + (texture(albedo_tex, UV * 3.0).r - 0.5) * edge_length * 0.4;
	if (along > front) {
		discard;
	}
	ALBEDO = texture(albedo_tex, UV).rgb;
	float glow = smoothstep(front - edge_length, front, along);
	EMISSION = edge_color * edge_energy * glow * glow;
	ROUGHNESS = 1.0;
}

void light() {
	float lit = smoothstep(-0.05, 0.12, dot(NORMAL, LIGHT)) * ATTENUATION;
	DIFFUSE_LIGHT += (LIGHT_IS_DIRECTIONAL ? mix(shade_color * 0.6, vec3(1.0), lit) : vec3(lit)) * LIGHT_COLOR / PI;
	float spot = smoothstep(0.94, 0.97, dot(NORMAL, normalize(LIGHT + VIEW)));
	DIFFUSE_LIGHT += 0.35 * spot * lit * LIGHT_COLOR;
}
