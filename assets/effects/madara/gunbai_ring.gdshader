shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// The air bends in a growing ring where Madara's war fan lands, with a thin pale edge. Round to the last picture: nothing of
// the square it is drawn on shows. `progress` 0 to 1 is played by gunbai_ring.tscn.

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float bend = 0.05;
uniform vec3 pale : source_color = vec3(1.0, 0.97, 0.9);

void vertex() {  // always faces the camera
	MODELVIEW_MATRIX[0] = vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0);
	MODELVIEW_MATRIX[1] = vec4(0.0, length(MODEL_MATRIX[0].xyz), 0.0, 0.0);
	MODELVIEW_MATRIX[2] = vec4(0.0, 0.0, length(MODEL_MATRIX[0].xyz), 0.0);
	MODELVIEW_MATRIX[3] = VIEW_MATRIX * MODEL_MATRIX[3];
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float far = length(at);
	float grown = 1.0 - pow(1.0 - progress, 3.0);
	float ring = mix(0.15, 0.82, grown);
	float wide = mix(0.16, 0.1, grown);
	float wave = exp(-pow((far - ring) / wide, 2.0));
	float leave = 1.0 - smoothstep(0.35, 1.0, progress);
	vec2 out_way = far > 0.001 ? at / far : vec2(0.0);
	vec3 bent = textureLod(screen, SCREEN_UV - vec2(out_way.x, out_way.y) * wave * bend * leave, 0.0).rgb;
	float edge = exp(-pow((far - ring) / 0.022, 2.0)) * leave * 0.55;
	ALBEDO = mix(bent, pale, edge);
	ALPHA = max(smoothstep(0.05, 0.4, wave) * step(0.001, leave), edge) * (1.0 - smoothstep(0.93, 1.0, far));
}
