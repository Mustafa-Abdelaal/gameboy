shader_type spatial;
// Black rocks thrown out of the middle: INSTANCE_CUSTOM: when, metres a second, upward share, how fast it turns. The instance's
// place says which way and from where.
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;

uniform float t;
uniform vec3 stone : source_color = vec3(0.035, 0.03, 0.045);
uniform vec3 glow : source_color = vec3(1.0, 0.35, 0.05);
uniform float falls = 9.0;

varying float hidden;

void vertex() {
	float age = t - INSTANCE_CUSTOM.x;
	hidden = step(age, 0.0);
	float turn = max(age, 0.0) * INSTANCE_CUSTOM.w;
	mat2 by = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	VERTEX.xy = by * VERTEX.xy;
	VERTEX.yz = by * VERTEX.yz;
	NORMAL.xy = by * NORMAL.xy;
	NORMAL.yz = by * NORMAL.yz;
	vec3 away = MODEL_MATRIX[3].xyz - NODE_POSITION_WORLD;
	vec3 way = normalize(vec3(away.x, 0.0, away.z) + vec3(0.0001, 0.0, 0.0)) + vec3(0.0, INSTANCE_CUSTOM.z, 0.0);
	vec3 world = (MODEL_MATRIX * vec4(VERTEX * (1.0 - hidden), 1.0)).xyz;
	world += way * INSTANCE_CUSTOM.y * max(age, 0.0) - vec3(0.0, falls * 0.5 * age * max(age, 0.0), 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(mat3(MODEL_MATRIX) * NORMAL, 0.0)).xyz);
}

void fragment() {
	if (hidden > 0.5) {
		discard;
	}
	float under = clamp(-NORMAL.y * 0.6 + 0.2, 0.0, 1.0);
	ALBEDO = stone * (1.0 + clamp(NORMAL.y, 0.0, 1.0)) + glow * under * under * 0.6;
}
