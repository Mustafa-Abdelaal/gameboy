shader_type spatial;
// Blue flames behind Archer in his ultimate's close-up: one sheet facing the camera, pushed back behind him.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 body : source_color = vec3(0.02, 0.22, 0.85);
uniform vec3 hot : source_color = vec3(0.3, 0.8, 1.0);
uniform float strength = 0.7;
uniform float behind_metres = 0.9;
uniform float rise_speed = 0.55;

void vertex() {
	vec4 middle = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	middle.z -= behind_metres;
	POSITION = PROJECTION_MATRIX * (middle + vec4(VERTEX.xy, 0.0, 0.0));
}

void fragment() {
	vec2 p = UV * vec2(1.6, 1.1) + vec2(0.0, TIME * rise_speed);
	float wave = texture(noise, p).r;
	float fine = texture(noise, UV * 3.1 + vec2(0.4, TIME * rise_speed * 1.8)).r;
	float side = abs(UV.x - 0.5 + (wave - 0.5) * 0.25) * 2.0;
	float up = 1.0 - UV.y;
	float shape = (1.0 - smoothstep(0.35, 1.0, side)) * (1.0 - smoothstep(0.25, 1.0, up + (0.55 - fine) * 0.8));
	float tongue = smoothstep(0.42, 0.72, wave * 0.6 + fine * 0.4);
	vec3 color = body * shape * (0.35 + tongue) + hot * shape * smoothstep(0.6, 0.85, fine) * tongue;
	ALBEDO = color * strength * smoothstep(0.0, 0.08, up);
}
