shader_type spatial;
// One of Star Rail's own effect pictures on a shape: a slash disc, a ring, a pillar, an emblem. The picture gives the
// strength, the three colours give the look. `additive` 1 only adds light, 0 covers what is behind (so black stays black).
// On the discs U runs round the arc and V from the inside (0) to the cutting edge (1).
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform sampler2D main_tex : source_color, repeat_enable, filter_linear_mipmap;
// 0 red, 1 green, 2 blue, 3 alpha, 4 the brightest, 5 the picture in its own colours, 6 no picture (a flat shape)
uniform int main_channel = 4;
uniform vec4 main_st = vec4(1.0, 1.0, 0.0, 0.0);  // scale, then offset
uniform vec2 main_scroll = vec2(0.0);  // over the whole life
uniform bool main_clamp = false;  // V stops at the picture's top and bottom instead of repeating
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 noise_st = vec4(2.0, 1.0, 0.0, 0.0);
uniform vec2 noise_scroll = vec2(0.0);
uniform float dissolve_from = 0.0;
uniform float dissolve_to = 0.0;
uniform float dissolve_soft = 0.2;
uniform float dissolve_start = 0.3;  // share of the life before it starts to break up
uniform float noise_bite = 0.0;  // how much the noise eats into the picture from the start
uniform vec4 color_hot : source_color = vec4(1.0);
uniform vec4 color_mid : source_color = vec4(0.5, 0.2, 1.0, 1.0);
uniform vec4 color_dark : source_color = vec4(0.03, 0.0, 0.08, 1.0);
uniform float hot_at = 0.7;
uniform float intensity = 1.0;
uniform float hot_gain = 1.0;
uniform float opacity = 1.0;
uniform float additive = 0.0;
uniform float gain = 1.0;
// The cutting edge: a thin line of light along V = 1.
uniform float rim_width = 0.0;
uniform float rim_at = 1.0;
uniform float rim_intensity = 2.0;
uniform vec4 rim_color : source_color = vec4(1.0);
// The sweep: the head runs round the arc in this share of the life, the tail follows. 0 = whole at once.
uniform float sweep_share = 0.0;
uniform float tail_start = 1.0;
uniform bool sweep_back = false;
uniform float inner_fade = 0.0;
uniform float outer_fade = 0.0;
uniform float side_fade = 0.0;  // both ends of U
uniform float frame_width = 0.0;  // above 0: only the outline of the square sheet, this thick
uniform float taper = 0.0;  // a flat sheet narrows to a point at the top
uniform int face_camera = 0;  // 1 fully, 2 only turning round its own height
uniform float roll = 0.0;
uniform float roll_speed = 0.0;
uniform float squash = 1.0;  // a camera-facing sheet's width for each metre of height
uniform bool quarter = false;  // the picture lies on its side: turn it a quarter
uniform float view_push = 0.0;
uniform bool from_centre = false;  // a round sheet whose V runs round it: U then runs round, V from the middle out

void vertex() {
	if (face_camera > 0) {
		vec3 centre = MODEL_MATRIX[3].xyz;
		vec3 across = normalize(INV_VIEW_MATRIX[0].xyz);
		vec3 up = INV_VIEW_MATRIX[1].xyz;
		if (face_camera == 2) {
			up = normalize(MODEL_MATRIX[1].xyz);
			across = normalize(cross(up, normalize(CAMERA_POSITION_WORLD - centre)));
		}
		float turned = roll + roll_speed * fx_age;
		float c = cos(turned);
		float s = sin(turned);
		float wide = VERTEX.x * squash;
		vec2 p = vec2(wide * c - VERTEX.y * s, wide * s + VERTEX.y * c);
		vec3 world = centre + across * p.x * length(MODEL_MATRIX[0].xyz) + up * p.y * length(MODEL_MATRIX[1].xyz);
		VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	}
	if (view_push != 0.0) {
		vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		world += normalize(CAMERA_POSITION_WORLD - world) * view_push;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	}
}

void fragment() {
	vec2 uv = from_centre ? vec2(UV.y, 1.0 - UV.x) : vec2(UV.x, 1.0 - UV.y);  // V up
	if (taper > 0.0) {
		float half_width = mix(1.0, 1.0 - taper, uv.y);
		uv.x = (uv.x - 0.5) / max(half_width, 0.001) + 0.5;
	}
	vec2 pic = quarter ? vec2(uv.y, uv.x) : uv;
	vec2 at = pic * main_st.xy + main_st.zw + main_scroll * fx_progress;
	if (main_clamp) {
		at.y = clamp(at.y, 0.004, 0.996);
	}
	vec4 picture = texture(main_tex, vec2(at.x, 1.0 - at.y));
	vec4 raw = main_channel == 6 ? vec4(1.0) : picture;
	float value = main_channel == 0 ? raw.r : main_channel == 1 ? raw.g : main_channel == 2 ? raw.b : main_channel == 3 ? raw.a
			: main_channel == 5 ? raw.a : max(raw.r, max(raw.g, raw.b));
	value = clamp(value * gain, 0.0, 1.0);
	vec2 noise_at = uv * noise_st.xy + noise_st.zw + noise_scroll * fx_progress;
	vec4 n4 = texture(noise_tex, vec2(noise_at.x, 1.0 - noise_at.y));
	float n = clamp(max(n4.r, n4.g) * 1.15, 0.0, 1.0);
	value *= mix(1.0, smoothstep(0.25, 0.75, n), noise_bite);
	float gone = mix(dissolve_from, dissolve_to, clamp((fx_progress - dissolve_start) / max(1.0 - dissolve_start, 0.001), 0.0, 1.0));
	float a = main_channel == 5 ? raw.a : value;
	if (gone > 0.0) {
		a *= smoothstep(gone * (1.0 + dissolve_soft) - dissolve_soft, gone * (1.0 + dissolve_soft), n);
	}
	float u = sweep_back ? 1.0 - uv.x : uv.x;
	if (sweep_share > 0.0) {
		float head = 1.0 - pow(1.0 - clamp(fx_progress / sweep_share, 0.0, 1.0), 2.0);
		a *= 1.0 - smoothstep(head * 1.1 - 0.1, head * 1.1, u);
	}
	if (tail_start < 1.0) {
		float tail = clamp((fx_progress - tail_start) / (1.0 - tail_start), 0.0, 1.0);
		a *= smoothstep(tail * 1.4 - 0.4, tail * 1.4, u + 0.001);
	}
	float rim = 0.0;
	if (rim_width > 0.0) {
		rim = 1.0 - smoothstep(rim_width * 0.35, rim_width, abs(uv.y - rim_at));
		rim *= sweep_share > 0.0 ? step(u, clamp(fx_progress / sweep_share, 0.0, 1.0) + 0.001) : 1.0;
		if (tail_start < 1.0) {
			rim *= smoothstep(-0.05, 0.05, u - (fx_progress - tail_start) / (1.0 - tail_start));
		}
	}
	if (inner_fade > 0.0) {
		a *= smoothstep(0.0, inner_fade, uv.y);
	}
	if (outer_fade > 0.0) {
		a *= smoothstep(0.0, outer_fade, 1.0 - uv.y);
	}
	if (side_fade > 0.0) {
		a *= smoothstep(0.0, side_fade, min(uv.x, 1.0 - uv.x));
		rim *= smoothstep(0.0, side_fade, min(uv.x, 1.0 - uv.x));
	}
	if (frame_width > 0.0) {
		float out_to = max(abs(UV.x - 0.5), abs(UV.y - 0.5)) * 2.0;
		a *= smoothstep(1.0 - 2.0 * frame_width, 1.0 - frame_width, out_to) * (1.0 - smoothstep(1.0 - 0.4 * frame_width, 1.0, out_to));
	}
	vec3 col = mix(color_dark.rgb, color_mid.rgb, smoothstep(0.0, hot_at, value));
	col = mix(col, color_hot.rgb * hot_gain, smoothstep(hot_at, 1.0, value));
	if (main_channel == 5) {
		col = raw.rgb * color_hot.rgb * hot_gain;
	}
	a = clamp(a * opacity, 0.0, 1.0) * fx_fade;
	rim = clamp(rim, 0.0, 1.0) * fx_fade;
	ALBEDO = col * intensity * a + rim_color.rgb * rim_intensity * rim;
	ALPHA = clamp(a * (1.0 - additive) + rim * 0.6, 0.0, 1.0);
}
