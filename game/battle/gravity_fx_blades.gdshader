shader_type spatial;
// Swords of dark glass with a lit edge, a cool spine and a gilt guard.
render_mode unshaded, blend_mix, depth_draw_always, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_blades.gdshaderinc"

uniform vec4 color_glass : source_color = vec4(0.16, 0.02, 0.09, 1.0);
uniform vec4 color_edge : source_color = vec4(1.0, 0.56, 0.2, 1.0);
uniform vec4 color_spine : source_color = vec4(0.3, 0.95, 0.82, 1.0);
uniform vec4 color_gilt : source_color = vec4(1.0, 0.72, 0.28, 1.0);
uniform vec4 color_hot : source_color = vec4(1.0, 0.95, 0.82, 1.0);
uniform float edge_intensity = 2.2;
uniform float hot_intensity = 2.2;

varying float flash;

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	Sword s = sword_state(r);
	vec3 up = -s.dir;
	vec3 face = motion == 0 ? vec3(0.0, 1.0, 0.0) : vec3(sin(r.w * TAU), 0.0, cos(r.w * TAU));
	if (abs(dot(face, up)) > 0.95) {
		face = vec3(1.0, 0.0, 0.0);
	}
	vec3 side = normalize(cross(up, face));
	vec3 fwd = cross(side, up);
	mat3 rot = mat3(side, up, fwd);
	float size = blade_length * s.size * step(0.001, fx_fade);
	vec3 pos = s.tip + rot * VERTEX * size;
	flash = clamp(s.flash, 0.0, 1.0);
	VERTEX = (MODELVIEW_MATRIX * vec4(pos, 1.0)).xyz;
	NORMAL = normalize(mat3(MODELVIEW_MATRIX) * (rot * NORMAL));
}

void fragment() {
	float facing = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - facing, 2.0);
	vec3 col;
	if (UV.x < 0.5) {
		float edge = smoothstep(0.55, 1.0, COLOR.r);
		float spine = smoothstep(0.25, 0.0, COLOR.r) * (0.55 + 0.45 * sin(UV.y * 26.0 - fx_age * 9.0));
		col = color_glass.rgb * (0.5 + facing) + color_edge.rgb * (edge * edge_intensity + rim * 0.8);
		col += color_spine.rgb * spine * 0.9;
	} else if (UV.x < 1.5) {
		col = color_gilt.rgb * (0.35 + facing * 0.55 + rim * 1.4 + COLOR.r * 0.5);
	} else {
		col = color_glass.rgb * 0.8 + color_edge.rgb * rim;
	}
	ALBEDO = mix(col, color_hot.rgb * hot_intensity, flash);
	ALPHA = clamp(fx_fade, 0.0, 1.0);
}
