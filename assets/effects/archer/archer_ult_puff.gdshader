shader_type spatial;
// Fire and smoke of Archer's ultimate: one quad a puff, painted with Star Rail's puff picture (red = light and shade, four puffs),
// eaten away from its edges as it ages. INSTANCE_CUSTOM: random, when it starts, how long it lives, heat (1 = white first,
// 0 = smoke from the start). The puff flies from the middle of the scene to its own place.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, skip_vertex_transform, shadows_disabled, fog_disabled;

uniform float t;
uniform sampler2D puffs : filter_linear_mipmap;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float starts_at = 0.45;  // of the way out
uniform vec3 white_hot : source_color = vec3(1.0, 0.9, 0.42);
uniform vec3 hot : source_color = vec3(1.0, 0.55, 0.05);
uniform vec3 warm : source_color = vec3(0.85, 0.15, 0.02);
uniform vec3 smoke : source_color = vec3(0.13, 0.09, 0.09);
uniform float strength = 1.6;
uniform float soft = 0.16;       // how wide the edge fades
uniform float white_from = 0.6;
uniform float cooling = 0.75;

varying float age;
varying float seed;
varying float heat;

void vertex() {
	seed = INSTANCE_CUSTOM.x;
	age = (t - INSTANCE_CUSTOM.y) / INSTANCE_CUSTOM.z;
	heat = INSTANCE_CUSTOM.w;
	float grown = 1.0 - pow(1.0 - clamp(age, 0.0, 1.0), 3.0);
	vec3 home = NODE_POSITION_WORLD;
	vec3 middle = mix(home, MODEL_MATRIX[3].xyz, mix(starts_at, 1.0, grown));
	float turn = (seed - 0.5) * (2.0 + age);
	vec2 at = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy;
	float size = length(MODEL_MATRIX[0].xyz) * mix(0.45, 1.0, grown);
	VERTEX = (VIEW_MATRIX * vec4(middle, 1.0)).xyz + vec3(at * size, 0.0);
}

void fragment() {
	if (age <= 0.0 || age >= 1.0) {
		discard;
	}
	vec2 cell = vec2(floor(fract(seed * 7.0) * 2.0), floor(fract(seed * 13.0) * 2.0));
	float puff = texture(puffs, (UV * 0.94 + 0.03 + cell) * 0.5).r;
	float grain = texture(noise, UV * 0.7 + vec2(seed * 5.0, seed * 3.0 + t * 0.25)).r;
	float round_edge = 1.0 - smoothstep(0.6, 1.0, length(UV * 2.0 - 1.0));
	float body = puff * round_edge;
	float eaten = smoothstep(0.35, 1.0, age) * 0.75;
	float shape = smoothstep(eaten, eaten + soft, body * (0.6 + grain * 0.8));
	float fire = min(heat, heat * (1.0 - age * cooling)) + (body - 0.5) * 1.1 + (grain - 0.5) * 0.5;
	vec3 color = mix(smoke * (0.5 + body), warm, smoothstep(0.12, 0.32, fire));
	color = mix(color, hot * strength, smoothstep(0.32, 0.55, fire));
	color = mix(color, white_hot * strength * 1.25, smoothstep(white_from, white_from + 0.3, fire));
	ALBEDO = color;
	ALPHA = shape * mix(0.75, 1.0, heat);
}
