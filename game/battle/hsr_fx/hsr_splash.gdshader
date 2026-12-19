shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// Saber's water splash: a shape texture lit by a "matcap" (a picture of a lit ball) through a normal map.

#include "res://game/battle/hsr_fx/hsr_common.gdshaderinc"

uniform sampler2D _MainTex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 _MainTex_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform sampler2D _NoiseTex : hint_default_transparent, filter_linear_mipmap, repeat_enable;
uniform vec4 _NoiseTex_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform sampler2D _NormalTex : hint_default_transparent, filter_linear_mipmap, repeat_enable;
uniform vec4 _NormalTex_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform sampler2D _MatCap : source_color, hint_default_white, filter_linear_mipmap, repeat_disable;
uniform vec4 _MainChannel = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec4 _MainColor = vec4(1.0);
uniform vec4 _MainSpeed = vec4(0.0, 0.0, 1.0, 0.0);
uniform vec4 _NoiseSpeed = vec4(0.0);
uniform vec4 _NormalSpeed = vec4(0.0);

void fragment() {
	if (hsr_culled(FRONT_FACING, _Cull)) {
		discard;
	}
	float n = hsr_noise(texture(_NoiseTex, hsr_uv(UV, _NoiseTex_ST, _NoiseSpeed.xy, TIME, false)));
	vec2 wobbled = UV + vec2(n * clamp(_NoiseSpeed.z, -1.0, 1.0));
	vec4 texel = texture(_MainTex, hsr_uv(wobbled, _MainTex_ST, _MainSpeed.xy, TIME, false));
	vec4 bump = texture(_NormalTex, hsr_uv(wobbled, _NormalTex_ST, _NormalSpeed.xy, TIME, false));
	vec2 slope = bump.rg * 2.0 - vec2(bump.a);
	vec3 normal = normalize(NORMAL + TANGENT * slope.x + BINORMAL * slope.y);
	vec3 lit = texture(_MatCap, vec2(normal.x * 0.5 + 0.5, 0.5 - normal.y * 0.5)).rgb;
	vec3 color = lit * _MainColor.rgb * COLOR.rgb * hsr_tint.rgb * hsr_boost(_MainSpeed.z) * hsr_intensity;
	float alpha = hsr_channel(texel, _MainChannel) * _MainColor.a
			* COLOR.a * hsr_tint.a;
	vec4 result = hsr_blend(color, alpha, _DstBlend);
	ALBEDO = result.rgb;
	ALPHA = result.a;
}
