shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The tall thin six-sided line that stands round a hero when the wave reaches him. It is drawn from the floor upward, stands a moment
// and draws together into the small mark at his chest (vfx_shield_mark.gdshader takes over there). It faces the camera.
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec3 core : source_color = vec3(0.95, 0.97, 1.0);
uniform vec3 edge : source_color = vec3(0.66, 0.6, 1.0);
uniform float glow = 1.25;
uniform float line = 0.008;  // metres, half the width
uniform vec2 tall = vec2(0.46, 0.88);  // half width and half height while it stands
uniform vec2 small = vec2(0.23, 0.2656);  // the mark
uniform float toward_camera = 0.95;  // as the mark
uniform float room = 2.4;  // metres, the size of the quad

void vertex() {
	vec3 middle = MODEL_MATRIX[3].xyz;
	middle += normalize(INV_VIEW_MATRIX[3].xyz - middle) * toward_camera;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], vec4(middle, 1.0));
}

float hexagon(vec2 p, vec2 size) {
	vec2 q = abs(p);
	return max(q.x - size.x, q.x * 0.5 + q.y * 0.8660254 - size.y * 0.8660254);
}

float stroke(float away, float wide) {
	float soft = max(fwidth(away), 0.0001);
	return 1.0 - smoothstep(wide, wide + soft * 1.5, abs(away));
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * room;
	float close = smoothstep(0.58, 0.88, progress);
	vec2 size = mix(tall, small, close);
	float away = hexagon(p, size);
	float up = (p.y + tall.y) / (2.0 * tall.y);
	float drawn = smoothstep(up - 0.08, up + 0.02, progress / 0.3 * 1.1);
	float running = exp(-pow((progress / 0.3 * 1.1 - up) * 6.0, 2.0)) * (1.0 - smoothstep(0.3, 0.42, progress));
	float lines = stroke(away, line);
	float halo = exp(-abs(away) * 30.0) * (0.22 + running * 0.4);
	float veil = step(away, 0.0) * running * 0.07;
	float life = 1.0 - smoothstep(0.86, 1.0, progress);
	ALBEDO = mix(edge, core, clamp(lines * 0.6 + running, 0.0, 1.0)) * glow;
	ALPHA = clamp(lines * 0.85 + halo + veil, 0.0, 1.0) * drawn * life;
}
