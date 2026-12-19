shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// Star Rail "ThreeChannel" / "TreeChannel": R, G and B of one texture are three masks, each with its
// own colour. R runs from _MainColorR (dim parts) to _MainColorR2 (bright parts); G and B add on top.

#include "res://game/battle/hsr_fx/hsr_common.gdshaderinc"

uniform sampler2D _MainTex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 _MainTex_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform sampler2D _MaskTex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 _MaskTex_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform sampler2D _NoiseTex : hint_default_transparent, filter_linear_mipmap, repeat_enable;
uniform vec4 _NoiseTex_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 _MainChannel = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec4 _MaskChannel = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec4 _MainColorR = vec4(1.0);
uniform vec4 _MainColorR2 = vec4(1.0);
uniform vec4 _MainColorG = vec4(0.0);
uniform vec4 _MainColorB = vec4(0.0);
uniform vec4 _MainSpeed = vec4(0.0, 0.0, 1.0, 0.0);
uniform vec4 _MaskSpeed = vec4(0.0);
uniform vec4 _NoiseSpeed = vec4(0.0);
uniform vec4 _NoiseSpeedG = vec4(0.0);
uniform bool hsr_main_clamp = false;
uniform bool hsr_mask_clamp = false;

void fragment() {
	if (hsr_culled(FRONT_FACING, _Cull)) {
		discard;
	}
	float n = hsr_noise(texture(_NoiseTex, hsr_uv(UV, _NoiseTex_ST, _NoiseSpeed.xy, TIME, false)));
	float n2 = hsr_noise(texture(_NoiseTex, hsr_uv(UV, _NoiseTex_ST, _NoiseSpeedG.xy, TIME, false)));
	vec2 offset = vec2(n * clamp(_NoiseSpeed.z, -1.0, 1.0), n2 * clamp(_NoiseSpeedG.z, -1.0, 1.0));
	vec4 texel = texture(_MainTex, hsr_uv(UV + offset, _MainTex_ST, _MainSpeed.xy, TIME, hsr_main_clamp));
	vec3 color = mix(_MainColorR.rgb, _MainColorR2.rgb, texel.r) * step(0.004, texel.r)
			+ _MainColorG.rgb * texel.g + _MainColorB.rgb * texel.b;
	color *= COLOR.rgb * hsr_tint.rgb * hsr_boost(_MainSpeed.z) * hsr_intensity;
	float mask = hsr_channel(texture(_MaskTex,
			hsr_uv(UV + offset * _MaskSpeed.z, _MaskTex_ST, _MaskSpeed.xy, TIME, hsr_mask_clamp)), _MaskChannel);
	float alpha = hsr_channel(texel, _MainChannel) * mask * COLOR.a * hsr_tint.a;
	vec4 result = hsr_blend(color, alpha, _DstBlend);
	ALBEDO = result.rgb;
	ALPHA = result.a;
}
