shader_type spatial;
// Thin streaks of light that fall for as long as the shot lasts. One quad each, turned round its falling line towards the
// camera. INSTANCE_CUSTOM: where in its fall it starts, speed, colour (0 silver, 1 blue), length.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, skip_vertex_transform, shadows_disabled, fog_disabled;

uniform float t;
uniform float high = 24.0;
uniform float low = -40.0;
uniform float metres_a_second = 42.0;
uniform float thinnest = 0.0011;  // of the distance, so that far ones do not flicker
uniform vec3 silver : source_color = vec3(0.75, 0.72, 0.75);
uniform vec3 blue : source_color = vec3(0.08, 0.45, 1.0);

varying float kind;

void vertex() {
	float down = fract(INSTANCE_CUSTOM.x + t * metres_a_second * INSTANCE_CUSTOM.y / (high - low));
	vec3 middle = MODEL_MATRIX[3].xyz + vec3(0.0, mix(high, low, down), 0.0);
	vec3 to_eye = CAMERA_POSITION_WORLD - middle;
	vec3 across = normalize(cross(vec3(0.0, 1.0, 0.0), to_eye) + vec3(0.0001, 0.0, 0.0));
	float wide = max(0.035, length(to_eye) * thinnest) * (1.0 + INSTANCE_CUSTOM.z);
	vec3 world = middle + across * VERTEX.x * wide + vec3(0.0, VERTEX.y * INSTANCE_CUSTOM.w, 0.0);
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	kind = INSTANCE_CUSTOM.z;
}

void fragment() {
	float ends = 1.0 - pow(abs(UV.y * 2.0 - 1.0), 3.0);
	float core = 1.0 - pow(abs(UV.x * 2.0 - 1.0), 2.0);
	ALBEDO = mix(silver * 0.6, blue * 2.2, step(0.5, kind)) * ends * core;
}
