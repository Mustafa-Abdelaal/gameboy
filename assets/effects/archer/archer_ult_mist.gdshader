shader_type spatial;
// Lit mist lying over the ground: large soft patches that drift. INSTANCE_CUSTOM: when, how long, random, how blue (0 = the
// violet haze of the dusk, 1 = lit by the swords, 2 = the torn,
// glaring splash of dust right where one struck).
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, skip_vertex_transform, shadows_disabled, fog_disabled;

uniform float t;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 dusk : source_color = vec3(0.27, 0.21, 0.33);
uniform vec3 lit : source_color = vec3(0.03, 0.42, 0.9);
uniform vec3 glare : source_color = vec3(0.62, 1.0, 1.0);
uniform vec3 glare_edge : source_color = vec3(0.0, 0.6, 1.0);
uniform float thick = 0.6;

varying float age;
varying float seed;
varying float blue;

void vertex() {
	age = (t - INSTANCE_CUSTOM.x) / INSTANCE_CUSTOM.y;
	seed = INSTANCE_CUSTOM.z;
	blue = INSTANCE_CUSTOM.w;
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz)) * mix(0.8, 1.15, clamp(age, 0.0, 1.0));
	VERTEX = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz + vec3(VERTEX.xy * size, 0.0);
}

void fragment() {
	if (age <= 0.0 || age >= 1.0) {
		discard;
	}
	float round_edge = 1.0 - clamp(length(UV * 2.0 - 1.0), 0.0, 1.0);
	float cloud = texture(noise, UV * vec2(0.5, 0.35) + vec2(seed * 7.0 + t * 0.06, seed * 3.0)).r;
	float body = smoothstep(0.0, 0.9, round_edge) * smoothstep(0.2, 0.9, cloud * 0.8 + round_edge * 0.5);
	float splash = clamp(blue - 1.0, 0.0, 1.0);
	float fine = texture(noise, UV * vec2(1.5, 0.9) + vec2(seed * 3.0, seed * 5.0 - t * 0.5)).r;
	float rag = round_edge * 1.1 + (fine - 0.5) * 1.5 + (cloud - 0.5) * 0.8;
	body = mix(body, smoothstep(0.42, 0.6, rag) * smoothstep(0.04, 0.3, round_edge), splash);
	ALBEDO = mix(dusk, lit, min(blue, 1.0)) * mix(0.7, 1.4, cloud);
	ALBEDO = mix(ALBEDO, mix(glare_edge, glare, smoothstep(0.75, 1.2, rag)), splash);
	ALPHA = body * mix(thick, 0.85, splash) * smoothstep(0.0, mix(0.2, 0.05, splash), age) * (1.0 - smoothstep(0.55, 1.0, age));
}
