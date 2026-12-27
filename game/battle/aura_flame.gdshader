shader_type spatial;
// One puff of a carried fire (AuraFx particles): a soft, flickering tongue turned to the camera.
// COLOR comes from the particle's colour ramp.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform float intensity = 1.6;
uniform float tall = 1.7;
uniform float speed = 2.5;
uniform float view_push = 0.12;
uniform float near_fade = 0.0;  // metres from the camera inside which a puff thins out to nothing

varying float seed;
varying float near;

void vertex() {
	vec3 centre = MODELVIEW_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 side = normalize(cross(up, -normalize(centre)));
	VERTEX = centre + side * VERTEX.x * size + up * VERTEX.y * size * tall;
	VERTEX -= normalize(VERTEX) * view_push;
	NORMAL = vec3(0.0, 0.0, 1.0);
	near = near_fade > 0.0 ? smoothstep(near_fade * 0.5, near_fade, length(centre)) : 1.0;
	seed = float(INSTANCE_ID) * 0.37;
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float h = 1.0 - UV.y;
	float n = gfx_noise(vec2(x * 2.5 + seed, h * 3.0 - TIME * speed + seed));
	float width = mix(0.9, 0.2, h);
	float body = 1.0 - smoothstep(0.1, 1.0, abs(x + (n - 0.5) * h * 1.3) / width);
	float a = body * smoothstep(0.0, 0.35, h) * (1.0 - smoothstep(0.45, 1.0, h + (0.5 - n) * 0.5));
	ALBEDO = COLOR.rgb * intensity;
	ALPHA = clamp(a * COLOR.a * near, 0.0, 1.0);
}
