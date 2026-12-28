shader_type spatial;
// Sparks thrown out of the middle, drawn along the way they fly. The instance's place = its way out times metres a second.
// INSTANCE_CUSTOM: when, how long, width, colour (0 first colour, 1 second).
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, skip_vertex_transform, shadows_disabled, fog_disabled;

uniform float t;
uniform vec3 color_a : source_color = vec3(1.0, 0.6, 0.15);
uniform vec3 color_b : source_color = vec3(0.7, 0.2, 1.0);
uniform float falls = 7.0;
uniform float tail_seconds = 0.06;

varying float age;
varying float kind;

void vertex() {
	float lived = t - INSTANCE_CUSTOM.x;
	age = lived / INSTANCE_CUSTOM.y;
	kind = INSTANCE_CUSTOM.w;
	vec3 speed = MODEL_MATRIX[3].xyz - NODE_POSITION_WORLD;
	float went = (1.0 - exp(-3.0 * max(lived, 0.0))) / 3.0;
	vec3 at = NODE_POSITION_WORLD + speed * went - vec3(0.0, falls * 0.5 * lived * lived, 0.0);
	vec3 now = speed * exp(-3.0 * max(lived, 0.0)) - vec3(0.0, falls * lived, 0.0);
	vec3 across = normalize(cross(now, CAMERA_POSITION_WORLD - at));
	vec3 world = at + now * tail_seconds * (VERTEX.y - 0.5) + across * VERTEX.x * INSTANCE_CUSTOM.z;
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
}

void fragment() {
	if (age <= 0.0 || age >= 1.0) {
		discard;
	}
	float core = 1.0 - pow(abs(UV.x * 2.0 - 1.0), 2.0);
	ALBEDO = mix(color_a, color_b, kind) * core * (1.0 - UV.y) * (1.0 - age * age) * 3.0;
}
