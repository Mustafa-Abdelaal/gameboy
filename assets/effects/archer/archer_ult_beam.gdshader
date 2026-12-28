shader_type spatial;
// The light trail of a sword that came down: shoots along the quad's own upright line to its foot, stays, thins out. A white
// core in a cyan sheath with a blue haze round it, thin at the foot (the blade's point) and wide above, with streaks running
// down it. INSTANCE_CUSTOM: when it falls, how long it stays, random, fan (0 = a trail; above 0 = one of the wide pale shafts
// that open out of the foot at the end, and how bright it is).
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, skip_vertex_transform, shadows_disabled, fog_disabled;

uniform float t;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float fall_seconds = 0.05;
uniform float brightness = 2.8;
uniform vec3 core : source_color = vec3(0.86, 0.99, 1.0);
uniform vec3 sheath : source_color = vec3(0.0, 0.82, 1.0);
uniform vec3 haze : source_color = vec3(0.02, 0.16, 0.95);
uniform vec3 shaft : source_color = vec3(0.05, 0.42, 1.0);

varying float age;
varying float stay;
varying float seed;
varying float fan;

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
	fan = INSTANCE_CUSTOM.w;
}

void fragment() {
	if (age < 0.0 || age > stay) {
		discard;
	}
	float up = 1.0 - UV.y;
	float front = 1.0 - age / fall_seconds;  // where the point of the falling light is, above the foot
	float reached = smoothstep(front, front + 0.12, up);
	float left = 1.0 - smoothstep(0.55, 1.0, age / stay);
	if (fan > 0.0) {
		float wide = mix(0.06, 1.0, up);
		float x = abs(UV.x * 2.0 - 1.0) / wide;
		float grain = texture(noise, vec2((UV.x - 0.5) / wide * 0.35 + seed * 7.0, up * 0.06 + seed)).r;
		float body = (1.0 - smoothstep(0.62, 1.0, x)) * mix(0.55, 1.15, grain) * smoothstep(0.0, 0.05, up);
		float hot = (1.0 - smoothstep(0.1, 0.55, x)) * smoothstep(0.55, 1.0, fan) + (1.0 - smoothstep(0.0, 0.3, up)) * 0.5;
		float share = body * fan * smoothstep(0.0, 0.06, age) * left * (1.0 - up * 0.35);
		ALBEDO = (shaft * 0.9 + core * hot * 1.7) * share;
		ALPHA = clamp(share * 0.55, 0.0, 1.0);
	} else {
		float wide = mix(0.12, 1.0, smoothstep(max(front, 0.0), max(front, 0.0) + 0.42, up)) * mix(0.3, 1.0, left);
		float x = abs(UV.x * 2.0 - 1.0) / wide;
		float thread = texture(noise, vec2(UV.x * 0.55 + seed * 5.0, up * 0.05 - t * 0.9 + seed * 3.0)).r;
		float middle = 1.0 - smoothstep(0.03, 0.17, x + (thread - 0.5) * 0.3);
		float sides = 1.0 - smoothstep(0.32, 0.62, x + (thread - 0.5) * 0.45);
		float around = pow(1.0 - clamp(x, 0.0, 1.0), 2.0);
		float share = reached * mix(0.5, 1.0, left) * (1.0 - smoothstep(0.6, 0.98, up));
		ALBEDO = (haze * around * 0.6 + sheath * sides * 1.15 + core * middle * brightness) * share;
		ALPHA = clamp(sides * 0.75 + middle + around * 0.25, 0.0, 1.0) * share;
	}
}
