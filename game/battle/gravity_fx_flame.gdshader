shader_type spatial;
// A standing fire: tongues of light on a quad turned to the camera, its foot on the layer's point.
// `detail` sets how many tongues the ragged top breaks into, `tall` the height against the width.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform vec4 color_hot : source_color = vec4(1.0, 0.86, 0.55, 1.0);
uniform vec4 color_mid : source_color = vec4(1.0, 0.32, 0.22, 1.0);
uniform vec4 color_edge : source_color = vec4(0.4, 0.06, 0.75, 1.0);
uniform float intensity = 2.0;
uniform float detail = 3.0;
uniform float speed = 3.0;
uniform float ragged = 0.9;
uniform float tall = 1.6;
uniform float view_push = 0.4;

void vertex() {
	vec3 centre = MODELVIEW_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 side = normalize(cross(up, -normalize(centre)));
	VERTEX = centre + side * VERTEX.x * size + up * (VERTEX.y + 0.45) * size * tall;
	VERTEX -= normalize(VERTEX) * view_push;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float h = 1.0 - UV.y;
	float n = gfx_noise(vec2(x * detail, h * detail * 0.8 - fx_age * speed)) * 0.65
			+ gfx_noise(vec2(x * detail * 2.4 + 9.0, h * detail * 2.0 - fx_age * speed * 1.7)) * 0.35;
	float bent = x + (n - 0.5) * ragged * h * 1.6;
	float half_width = pow(clamp(1.0 - h, 0.0, 1.0), 0.6) * smoothstep(-0.05, 0.22, h) * 0.85 + 0.001;
	float body = 1.0 - smoothstep(0.35, 1.05, abs(bent) / half_width);
	float lick = smoothstep(0.02, 0.55, (1.0 - h) - (1.0 - n) * ragged * 0.75);
	float a = body * lick * smoothstep(0.0, 0.1, h);
	float hot = pow(clamp(1.0 - h * 1.6, 0.0, 1.0), 1.5) * body;
	vec3 col = mix(color_edge.rgb, color_mid.rgb, smoothstep(0.15, 0.75, a));
	col = mix(col, color_hot.rgb, clamp(hot, 0.0, 1.0));
	ALBEDO = col * intensity;
	ALPHA = clamp(a * fx_fade, 0.0, 1.0);
}
