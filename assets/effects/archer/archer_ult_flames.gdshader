shader_type spatial;
// Blue flames behind Archer at the start of his ultimate: one sheet facing the camera, pushed back behind him. The sheet covers
// what is behind it (dark blue between the tongues), so the flames stay deep blue on any background.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.045, 0.035, 0.12);
uniform vec3 body : source_color = vec3(0.015, 0.09, 0.5);
uniform vec3 hot : source_color = vec3(0.08, 0.5, 1.0);
uniform float strength = 0.3;
uniform float cover = 0.94;
uniform float behind_metres = 0.6;
uniform float rise_speed = 0.55;

void vertex() {
	vec4 middle = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	middle.z -= behind_metres;
	POSITION = PROJECTION_MATRIX * (middle + vec4(VERTEX.xy, 0.0, 0.0));
}

void fragment() {
	vec2 p = UV * vec2(1.6, 0.8) + vec2(0.0, TIME * rise_speed);
	float wave = texture(noise, p, 1.0).r;
	float fine = texture(noise, UV * vec2(3.1, 1.6) + vec2(0.4, TIME * rise_speed * 1.8), 1.0).r;
	float side = abs(UV.x - 0.5 + (wave - 0.5) * 0.25) * 2.0;
	float up = 1.0 - UV.y;
	float shape = (1.0 - smoothstep(0.55, 0.95, side)) * (1.0 - smoothstep(0.55, 1.0, up + (0.55 - fine) * 0.5));
	float tongue = smoothstep(0.5, 0.78, wave * 0.6 + fine * 0.4);
	float foot = smoothstep(0.0, 0.08, up);
	vec3 color = mix(deep, body * strength, tongue) + hot * smoothstep(0.58, 0.8, fine) * tongue * strength;
	ALBEDO = color * shape * foot;
	ALPHA = shape * cover * foot;
}
