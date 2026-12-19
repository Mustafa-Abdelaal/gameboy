shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// Star Rail "DissolveM" / "DissolveSwirl" on a mesh: the dissolve plus a coloured rim (fresnel).

#include "res://game/battle/hsr_fx/hsr_dissolve_body.gdshaderinc"

uniform vec4 _Fresnel = vec4(0.0);      // x = rim strength
uniform vec4 _FresnelColor = vec4(0.0);
uniform float _AbsNoV = 0.0;            // 1 = treat back faces like front faces
uniform float hsr_fresnel_power = 3.0;  // how tight the rim is (guess)

void fragment() {
	if (hsr_culled(FRONT_FACING, _Cull)) {
		discard;
	}
	vec4 surface = hsr_dissolve_surface(UV, TIME, hsr_life);
	float facing = dot(normalize(NORMAL), VIEW);
	facing = clamp((_AbsNoV > 0.5 || !FRONT_FACING) ? abs(facing) : facing, 0.0, 1.0);
	float rim = pow(1.0 - facing, hsr_fresnel_power) * max(_Fresnel.x, 0.0);
	vec3 color = (surface.rgb + _FresnelColor.rgb * rim) * COLOR.rgb * hsr_tint.rgb * hsr_intensity;
	vec4 result = hsr_blend(color, surface.a * COLOR.a * hsr_tint.a, _DstBlend);
	ALBEDO = result.rgb;
	ALPHA = result.a;
}
