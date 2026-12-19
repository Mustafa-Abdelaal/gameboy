shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// Star Rail "OneChannel" glow: one channel of a texture, tinted and lit up.

#include "res://game/battle/hsr_fx/hsr_common.gdshaderinc"

uniform sampler2D _MainTex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 _MainTex_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 _MainChannel = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec4 _MainChannelRGB = vec4(0.0);
uniform vec4 _MainColor = vec4(1.0);
uniform float _EmissionIntensity = 1.0;
uniform float _Opacity = 1.0;
uniform bool hsr_main_clamp = false;

void fragment() {
	if (hsr_culled(FRONT_FACING, _Cull)) {
		discard;
	}
	vec4 texel = texture(_MainTex, hsr_uv(UV, _MainTex_ST, vec2(0.0), 0.0, hsr_main_clamp));
	vec3 color = _MainColor.rgb * COLOR.rgb * hsr_tint.rgb * hsr_shade(texel, _MainChannelRGB)
			* max(_EmissionIntensity, 1.0) * hsr_intensity;
	float alpha = hsr_channel(texel, _MainChannel) * _MainColor.a
			* _Opacity * COLOR.a * hsr_tint.a;
	vec4 result = hsr_blend(color, alpha, _DstBlend);
	ALBEDO = result.rgb;
	ALPHA = result.a;
}
