shader_type spatial;
// Added light on a quad: 0 soft glow, 1 starburst of spikes, 2 shock ring, 3 lightning arcs,
// 4 glowing cracks. Turned to the camera when `billboard` is on, else as the mesh lies.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform int kind = 0;
uniform bool billboard = true;
uniform vec4 color_a : source_color = vec4(1.0);
uniform vec4 color_b : source_color = vec4(0.5, 0.2, 1.0, 1.0);
uniform float intensity = 1.0;
uniform float falloff = 2.0;
uniform float width = 0.08;
uniform float detail = 12.0;
uniform float speed = 1.0;
uniform float roll_speed = 0.0;
// How much of the toward-camera push a glow gets, so floors and bodies do not slice it.
uniform float view_push = 0.0;

void vertex() {
	if (billboard) {
		vec3 centre = MODELVIEW_MATRIX[3].xyz;
		float size = length(MODEL_MATRIX[0].xyz);
		float a = roll_speed * fx_age;
		vec2 p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * size;
		VERTEX = centre + vec3(p, 0.0);
		VERTEX -= normalize(VERTEX) * view_push;
	} else {
		VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	}
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x) / TAU + 0.5;
	float edge = 1.0 - smoothstep(0.85, 1.0, r);
	float a = 0.0;
	float hot = 0.0;
	if (kind == 0) {
		a = pow(clamp(1.0 - r, 0.0, 1.0), falloff);
		hot = pow(clamp(1.0 - r, 0.0, 1.0), falloff * 3.0);
	} else if (kind == 1) {
		float n = gfx_ring_noise(vec2(ang * detail, fx_age * speed), detail);
		float n2 = gfx_ring_noise(vec2(ang * detail * 3.0, 7.0 + fx_age * speed), detail * 3.0);
		float reach = 0.15 + 0.85 * pow(n, 3.0) + 0.3 * pow(n2, 5.0);
		a = pow(clamp(1.0 - r / reach, 0.0, 1.0), falloff) + pow(clamp(1.0 - r * 2.2, 0.0, 1.0), 2.0);
		hot = pow(clamp(1.0 - r * 2.5, 0.0, 1.0), 2.0);
	} else if (kind == 2) {
		float wob = (gfx_ring_noise(vec2(ang * detail, fx_age * speed), detail) - 0.5) * width;
		float d = (0.86 - r - wob) / width;
		a = d < 0.0 ? exp(-d * d * 12.0) : exp(-d * falloff);
		hot = exp(-d * d * 20.0);
		a *= edge;
	} else if (kind == 3) {
		float step_t = floor(fx_age * speed);
		for (int i = 0; i < 3; i++) {
			float fi = float(i);
			float n = gfx_noise(vec2(r * detail + fi * 17.0, step_t * 3.1 + fi)) - 0.5;
			n += 0.5 * (gfx_noise(vec2(r * detail * 3.0, step_t * 7.7 + fi * 5.0)) - 0.5);
			float dir = gfx_hash(vec2(fi, step_t));
			float d = abs(fract(ang - dir + 0.5) - 0.5) * TAU * r - n * 0.22;
			a += exp(-abs(d) / (width * 0.35)) * smoothstep(0.12, 0.3, r) * (1.0 - smoothstep(0.55, 1.0, r));
		}
		hot = a * a * 0.6;
	} else {
		float warp = gfx_noise(p * 4.0) * 0.12 + gfx_noise(p * 11.0) * 0.05;
		float cells = gfx_ring_noise(vec2(ang * detail + warp * detail, r * 3.0), detail);
		float line = exp(-abs(cells - 0.5) / width);
		float spread = smoothstep(0.0, 0.3, fx_progress);
		a = line * (1.0 - smoothstep(spread * 0.5, spread * 0.95 + 0.001, r + warp));
		a += 0.35 * pow(clamp(1.0 - r * 1.6, 0.0, 1.0), 2.0);
		hot = line * pow(clamp(1.0 - r * 1.4, 0.0, 1.0), 2.0);
	}
	vec3 col = mix(color_b.rgb, color_a.rgb, clamp(hot, 0.0, 1.0));
	ALBEDO = col * intensity;
	ALPHA = clamp(a * fx_fade * color_a.a, 0.0, 1.0);
}
