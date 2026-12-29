shader_type spatial;
// The small bright specks that drift round the flower (specks.glb), each facing the camera.
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec3 colour : source_color;
uniform float brightness;
// set by rho_aias.gd
uniform float unwind;
uniform float broken;
uniform float age;

varying float twinkle;

void vertex() {
	float size = COLOR.r * 0.1;
	float rand = COLOR.g;
	vec2 corner = (UV - 0.5) * size;
	vec3 middle = vec3(UV2 * (mix(0.25, 1.0, unwind) + 0.5 * broken), VERTEX.z * unwind);
	middle.xy += 0.03 * vec2(sin(age * 1.7 + rand * 40.0), cos(age * 1.3 + rand * 23.0));
	middle.y += 0.05 * fract(age * 0.35 + rand) - 0.025;
	float scale = length(MODEL_MATRIX[0].xyz);
	VERTEX = (MODELVIEW_MATRIX * vec4(middle, 1.0)).xyz + vec3(corner.x, corner.y, 0.0) * scale;
	MODELVIEW_MATRIX = mat4(1.0);
	twinkle = pow(0.5 + 0.5 * sin(age * 6.0 * (0.5 + rand) + rand * 60.0), 2.0);
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = colour * brightness;
	ALPHA = (1.0 - smoothstep(0.3, 1.0, r)) * twinkle * unwind * (1.0 - broken);
}
