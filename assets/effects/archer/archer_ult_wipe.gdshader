shader_type canvas_item;
// A huge blade flying past the lens: it covers the whole picture in slanted bands of cyan and white, then its tail runs away
// from the left edge to a point low in the picture. Drawn over the scene, under the battle display.
uniform float share;    // 0 not there, 0.35 to 0.55 the whole picture, 1 gone
uniform vec2 point = vec2(0.6, 0.86);
uniform float slant = 0.17;
uniform vec3 deep : source_color = vec3(0.0, 0.62, 0.95);
uniform vec3 bright : source_color = vec3(0.02, 0.85, 1.0);
uniform vec3 pale : source_color = vec3(0.94, 0.99, 1.0);
uniform vec3 steel : source_color = vec3(0.62, 0.68, 0.74);

float band(float y, float from, float to, float soft) {
	return smoothstep(from - soft, from + soft, y) * (1.0 - smoothstep(to - soft, to + soft, y));
}

void fragment() {
	vec2 at = SCREEN_UV;
	// in: from the left, its front edge slanted
	float in_at = share / 0.3 * 1.5 - 0.1 - 0.4 * abs(at.y - 0.5);
	float cover = smoothstep(at.x - 0.06, at.x + 0.06, in_at);
	// out: what is left is a wedge between the left edge and the point
	float gone = smoothstep(0.5, 1.0, share);
	float along = clamp((point.x - at.x) / point.x, 0.0, 1.0);
	float mid = point.y - along * mix(0.42, 0.62, gone);
	float half_wide = along * mix(1.6, 0.0, sqrt(gone)) + mix(1.4, 0.0, smoothstep(0.5, 0.62, share));
	float y = (at.y - mid) / max(half_wide, 0.001);
	cover *= share < 0.5 ? 1.0 : 1.0 - smoothstep(0.85, 1.0, abs(y));
	float edge = share < 0.5 ? 0.0 : smoothstep(0.55, 0.92, abs(y)) * smoothstep(0.55, 0.7, share);
	float lines = at.y - at.x * slant + 0.02 * sin(at.x * 5.0);
	// racing past: everything soft along the way it flies, a bright cyan flat with one white streak above and a white one below
	float fine = 0.5 + 0.5 * sin(lines * 90.0 + sin(at.x * 3.0) * 1.5);
	vec3 whole = mix(bright, deep, band(lines, 0.2, 0.5, 0.12)) * (0.97 + 0.04 * fine);
	whole = mix(whole, pale, (1.0 - smoothstep(-0.02, 0.1, lines)) * 0.9);
	whole = mix(whole, pale, band(lines, 0.6, 0.86, 0.07));
	whole = mix(whole, deep * 0.55, smoothstep(0.86, 1.1, lines) * 0.6);
	// what is left of it: the end of a steel blade, one side light and one in shade, a line cut along the middle
	vec3 blade = mix(steel, pale, smoothstep(-0.7, -0.05, y));
	blade = mix(blade, steel * 0.5, smoothstep(0.0, 0.06, y));
	blade = mix(blade, steel * 0.9, smoothstep(0.3, 0.8, y));
	blade = mix(blade, deep * 0.4, band(y, -0.03, 0.03, 0.015));
	blade = mix(blade, bright, band(y, 0.3, 0.36, 0.02) * 0.8);
	vec3 color = mix(whole, blade, smoothstep(0.55, 0.75, share));
	color = mix(color, bright, edge);
	COLOR = vec4(color, cover);
}
