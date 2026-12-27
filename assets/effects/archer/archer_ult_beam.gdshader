shader_type spatial;
// The light trail of a sword that came down: shoots along the quad's own upright line to its foot, stays, thins out. A dense
// white core with a blue sheath that covers what is behind it. INSTANCE_CUSTOM: when it falls, how long it stays, random, unused.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, skip_vertex_transform, shadows_disabled, fog_disabled;

uniform float t;
uniform float fall_seconds = 0.07;
uniform vec3 core : source_color = vec3(0.8, 0.98, 1.0);
uniform vec3 sheath : source_color = vec3(0.04, 0.66, 1.0);

varying float age;
varying float stay;
varying float seed;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec3 up = MODEL_MATRIX[1].xyz;
	vec3 middle = foot + up * (VERTEX.y + 0.5);
	vec3 across = normalize(cross(up, CAMERA_POSITION_WORLD - middle));
	middle += across * VERTEX.x * length(MODEL_MATRIX[0].xyz);
	VERTEX = (VIEW_MATRIX * vec4(middle, 1.0)).xyz;
	age = t - INSTANCE_CUSTOM.x;
	stay = INSTANCE_CUSTOM.y;
	seed = INSTANCE_CUSTOM.z;
}

void fragment() {
	if (age < 0.0 || age > stay) {
		discard;
	}
	float up = 1.0 - UV.y;
	float reached = step(1.0 - age / fall_seconds, up);
	float left = 1.0 - smoothstep(0.45, 1.0, age / stay);
	float x = abs(UV.x * 2.0 - 1.0) / max(left, 0.05);
	float thread = 0.75 + 0.25 * sin(UV.x * 40.0 + seed * 30.0);
	float middle = (1.0 - smoothstep(0.1, 0.42, x));
	float sides = (1.0 - smoothstep(0.2, 1.0, x)) * thread;
	float share = reached * (0.35 + 0.65 * left) * (1.0 - smoothstep(0.75, 1.0, up) * 0.4);
	ALBEDO = (sheath * sides * 0.9 + core * middle * 1.9) * share;
	ALPHA = clamp(sides * 0.55 + middle, 0.0, 1.0) * share * 0.85;
}
