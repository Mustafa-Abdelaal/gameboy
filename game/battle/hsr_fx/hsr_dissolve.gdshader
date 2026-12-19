shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// Star Rail "Dissolve" / "DissolveSwirl" (the plain dissolve).

#include "res://game/battle/hsr_fx/hsr_dissolve_body.gdshaderinc"

void fragment() {
	if (hsr_culled(FRONT_FACING, _Cull)) {
		discard;
	}
	vec4 surface = hsr_dissolve_surface(UV, TIME, hsr_life);
	vec4 result = hsr_blend(surface.rgb * COLOR.rgb * hsr_tint.rgb * hsr_intensity,
			surface.a * COLOR.a * hsr_tint.a, _DstBlend);
	ALBEDO = result.rgb;
	ALPHA = result.a;
}
