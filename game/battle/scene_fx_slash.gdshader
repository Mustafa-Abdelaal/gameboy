shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
// A slash arc on a quad: a crescent (thin at both tips) with a bright head that sweeps along it,
// and a tail that fades behind the head. Every number is a material uniform fed from the
// SceneFxLayer data; only `progress` changes per spawn (instance uniform).

instance uniform float progress = 0.0;
// 1 = full brightness; below 1 when the player switched screen flashes off (set per spawn, never on the shared material).
instance uniform float strength = 1.0;
uniform vec4 color_start : source_color = vec4(1.0);
uniform vec4 color_end : source_color = vec4(1.0);
uniform vec4 core_color : source_color = vec4(1.0);
uniform float color_mix_from = 0.0;
uniform float sweep_end = 0.5;
uniform float hold_until = 1.0;
uniform float brightness = 1.0;
uniform float arc_degrees = 140.0;
uniform float arc_width = 0.3;
uniform float tail = 0.6;
uniform float sweep_power = 0.5;
uniform float flicker = 0.0;
uniform float flicker_speed = 30.0;
uniform bool billboard = true;
uniform float roll_degrees = 0.0;

float hash(float x) {
	return fract(sin(x * 91.3458) * 47453.5453);
}

void vertex() {
	if (billboard) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
				vec4(normalize(cross(INV_VIEW_MATRIX[1].xyz, INV_VIEW_MATRIX[2].xyz)) * length(MODEL_MATRIX[0].xyz), 0.0),
				INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz),
				INV_VIEW_MATRIX[2] * length(MODEL_MATRIX[2].xyz),
				MODEL_MATRIX[3]);
	}
}

void fragment() {
	// The arc is the part of a circle (radius 1) inside +-arc_degrees/2 around "up" (screen top).
	vec2 p = UV * 2.0 - 1.0;
	p.y = -p.y;
	float cr = cos(radians(roll_degrees));
	float sr = sin(radians(roll_degrees));
	p = vec2(p.x * cr - p.y * sr, p.x * sr + p.y * cr);
	float r = length(p);
	float ang = atan(p.x, p.y);  // 0 at the top, grows clockwise
	float half_arc = radians(arc_degrees) * 0.5;
	float along = clamp(ang / half_arc * 0.5 + 0.5, 0.0, 1.0);  // 0 at one tip, 1 at the other
	float inside = step(abs(ang), half_arc);
	// Thickness: widest in the middle, a point at both tips.
	float thick = arc_width * sin(along * 3.14159265);
	float across = 1.0 - clamp(abs(r - (1.0 - arc_width * 0.5)) / max(thick * 0.5, 0.001), 0.0, 1.0);
	// The bright head: fast at first, then slows (sweep_power below 1).
	float head = pow(clamp(progress / max(sweep_end, 0.001), 0.0, 1.0), sweep_power) * (1.0 + tail);  // runs past the tip so the tail clears
	float behind = (head - along) / max(tail, 0.001);
	float lit = step(0.0, behind) * (1.0 - clamp(behind, 0.0, 1.0));
	float hot = pow(across, 2.5) * lit;
	float fade_out = 1.0 - clamp((progress - hold_until) / max(1.0 - hold_until, 0.001), 0.0, 1.0);
	float mixv = clamp((progress - color_mix_from) / max(1.0 - color_mix_from, 0.001), 0.0, 1.0);
	vec3 col = mix(color_start.rgb, color_end.rgb, mixv);
	col = mix(col, core_color.rgb, clamp(hot * 1.2, 0.0, 1.0));
	float flick = 1.0 - flicker * hash(floor(progress * flicker_speed));
	ALBEDO = col * brightness * flick;
	ALPHA = clamp(across * lit * inside * fade_out * mix(color_start.a, color_end.a, mixv), 0.0, 1.0) * strength;
}
