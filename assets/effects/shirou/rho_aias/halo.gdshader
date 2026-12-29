shader_type spatial;
// The soft magenta air round the whole flower, behind it. Weak behind the petals so the gaps stay dark.
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, shadows_disabled, fog_disabled;

uniform vec3 colour : source_color;
uniform float cover;         // how much it hides of what is behind
uniform float strength;      // the light it adds
uniform float half_size;     // half the card's width, in radii of the flower
// set by rho_aias.gd
uniform float unwind;
uniform float broken;

void vertex() {
	// faces the camera, and is squeezed along the shield's own axis when seen from the side
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz));
	vec3 middle = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz;
	vec3 axis = normalize((VIEW_MATRIX * vec4(MODEL_MATRIX[2].xyz, 0.0)).xyz);
	vec2 way = length(axis.xy) > 0.001 ? normalize(axis.xy) : vec2(1.0, 0.0);
	vec2 p = VERTEX.xy * size.x;
	p = way * p.x * mix(0.5, 1.0, abs(axis.z)) + vec2(-way.y, way.x) * p.y;
	VERTEX = middle + vec3(p, 0.0);
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	float r = length(UV * 2.0 - 1.0) * half_size;
	float glow = smoothstep(0.35, 0.9, r) * exp(-pow(max(r - 0.8, 0.0) / 0.3, 2.0)) * (1.0 - smoothstep(half_size * 0.8, half_size, r));
	glow *= smoothstep(0.1, 0.9, unwind) * (1.0 - broken);
	ALBEDO = colour * glow * (cover + strength);
	ALPHA = glow * cover;
	PREMUL_ALPHA_FACTOR = 1.0;
}
