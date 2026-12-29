shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The thin six-sided line round a hero's upper body that settles into the small mark at his chest (MarkArrival moves the
// numbers). With `settled` = 1 it draws exactly what vfx_shield_mark.gdshader draws, so the change to the lasting mark cannot be
// seen: change the two together. Lengths inside are shares of the mark's width.
uniform vec4 color : source_color = vec4(0.7, 0.75, 1.0, 1.0);
uniform float width = 0.46;  // metres, the mark
uniform float line = 0.013;
uniform float crest_share = 0.85;
uniform float shine = 0.22;
uniform float strength = 0.55;
uniform float toward_camera = 0.95;
uniform vec2 large = vec2(0.34, 0.5);  // metres, half its width and half its height while it stands round him
uniform float large_line = 0.0045;  // metres, half its line
uniform float room = 1.5;  // metres, the size of the quad
uniform float settled : hint_range(0.0, 1.0) = 0.0;
uniform float drawn : hint_range(0.0, 1.0) = 0.0;  // from the bottom up

void vertex() {
	vec3 middle = MODEL_MATRIX[3].xyz;
	middle += normalize(INV_VIEW_MATRIX[3].xyz - middle) * toward_camera;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], vec4(middle, 1.0));
}

float hexagon(vec2 p, vec2 size) {
	vec2 q = abs(p);
	return max(q.x - size.x, q.x * 0.5 + q.y * 0.8660254 - size.y * 0.8660254);
}

float crest(vec2 p) {
	vec2 q = vec2(abs(p.x), p.y);
	float sides = length(q - vec2(-0.22, 0.06)) - 0.4;
	return max(max(sides, q.x - 0.17), q.y - 0.18);
}

float stroke(float away, float wide) {
	float soft = max(fwidth(away), 0.0001);
	return 1.0 - smoothstep(wide, wide + soft * 1.5, abs(away));
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * room / width;
	vec2 size = mix(large / width, vec2(0.5, 0.5773503), settled);
	float outer = hexagon(p, size);
	float inner = crest(p);
	float thin = line * 0.5;
	float crest_now = crest_share * smoothstep(0.45, 1.0, settled);
	float up = (p.y + size.y) / (2.0 * size.y);
	float head = drawn * 1.12;
	float shown = smoothstep(up - 0.08, up + 0.02, head);
	float running = exp(-pow((head - up) * 6.0, 2.0)) * (1.0 - smoothstep(0.85, 1.0, drawn));
	float lines = max(stroke(outer, mix(large_line / width, thin, settled)), stroke(inner, thin * 0.8) * crest_now);
	float middle_line = stroke(p.x, thin * 0.5) * step(inner, 0.0) * crest_now * 0.7;
	float halo = (exp(-abs(outer) * 26.0) + exp(-abs(inner) * 30.0) * crest_now * 0.6) * shine;
	float edge = mix(1.0, 1.0 - smoothstep(0.62, 0.78, length(p)), smoothstep(0.9, 1.0, settled));
	ALBEDO = color.rgb * (1.0 + running);
	ALPHA = clamp((max(lines, middle_line) + halo * (1.0 + running * 2.0)) * strength, 0.0, 1.0) * edge * color.a * shown;
}
