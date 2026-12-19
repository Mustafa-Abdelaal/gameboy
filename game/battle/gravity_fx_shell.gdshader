shader_type spatial;
// A shell of light: the shock sphere (bright at its outline), or with `upright` on, a pillar that
// streaks upward and dies out toward the top.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform vec4 color_a : source_color = vec4(1.0, 0.9, 1.0, 1.0);
uniform vec4 color_b : source_color = vec4(0.45, 0.15, 1.0, 1.0);
uniform float intensity = 2.0;
uniform float rim_power = 2.0;
uniform bool upright = false;
uniform float detail = 10.0;
uniform float speed = 2.0;
uniform float streakiness = 0.6;

void fragment() {
	float facing = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float n = gfx_ring_noise(vec2(UV.x * detail, UV.y * (upright ? 2.0 : 6.0) + fx_age * speed), detail);
	float n2 = gfx_ring_noise(vec2(UV.x * detail * 3.0, UV.y * 4.0 + fx_age * speed * 2.0), detail * 3.0);
	float streak = mix(1.0, pow(n * 0.6 + n2 * 0.4, 2.0) * 2.6, streakiness);
	float a;
	float hot;
	if (upright) {
		// CylinderMesh's side uses the top half of UV.y: 0 at its top edge, 0.5 at its foot.
		float h = 1.0 - clamp(UV.y * 2.0, 0.0, 1.0);
		a = pow(1.0 - h, 1.6) * pow(facing, rim_power * 0.5) * streak;
		hot = pow(1.0 - h, 4.0) * facing;
	} else {
		a = pow(1.0 - facing, rim_power) * streak;
		hot = pow(1.0 - facing, rim_power * 2.0);
	}
	ALBEDO = mix(color_b.rgb, color_a.rgb, clamp(hot, 0.0, 1.0)) * intensity;
	ALPHA = clamp(a * fx_fade, 0.0, 1.0);
}
