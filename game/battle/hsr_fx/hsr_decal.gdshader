shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// Star Rail "Decal": a mark on the ground, drawn on a flat quad laid on the floor. With
// _TurnOnAnnularUV the texture wraps around the centre (u = angle, v = distance from the middle).

#include "res://game/battle/hsr_fx/hsr_common.gdshaderinc"

uniform sampler2D _MainTex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 _MainTex_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform sampler2D _MaskTex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 _MaskTex_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform sampler2D _NoiseTex : hint_default_transparent, filter_linear_mipmap, repeat_enable;
uniform vec4 _NoiseTex_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 _MainChannel = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec4 _MaskChannel = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec4 _MainColor = vec4(1.0);
uniform float _MainColorScale = 1.0;
uniform vec4 _MainSpeed = vec4(0.0, 0.0, 1.0, 0.0);
uniform vec4 _MaskSpeed = vec4(0.0);
uniform vec4 _NoiseSpeed = vec4(0.0);
uniform float _TurnOnAnnularUV = 0.0;
uniform float _EnableClip = 0.0;
uniform float _DecalClip = 0.5; // radius (in UV) outside which nothing draws, when _EnableClip
// Clamps v only, so a ring still wraps around. Star Rail's rings tile v (10 or 30 times) and rely on it.
uniform bool hsr_main_clamp = true;
uniform bool hsr_mask_clamp = false;

void fragment() {
	vec2 centred = UV - vec2(0.5);
	float radius = length(centred);
	if (hsr_culled(FRONT_FACING, _Cull) || (_EnableClip > 0.5 && radius > _DecalClip)) {
		discard;
	}
	vec2 uv = UV;
	if (_TurnOnAnnularUV > 0.5) {
		uv = vec2(atan(-centred.y, centred.x) / TAU + 0.5, 1.0 - radius * 2.0);
	}
	float n = hsr_noise(texture(_NoiseTex, hsr_uv(uv, _NoiseTex_ST, _NoiseSpeed.xy, TIME, false)));
	vec2 wobbled = uv + vec2(n * clamp(_NoiseSpeed.z, -1.0, 1.0));
	vec2 main_uv = hsr_uv(wobbled, _MainTex_ST, _MainSpeed.xy, TIME, false);
	if (hsr_main_clamp) {
		main_uv.y = clamp(main_uv.y, 0.002, 0.998);
	}
	// The angle jumps from 1 to 0 on one line; the mip level comes from the plain UV to avoid a seam there.
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	vec4 texel = textureGrad(_MainTex, main_uv, dx * _MainTex_ST.xy, dy * _MainTex_ST.xy);
	float mask = hsr_channel(textureGrad(_MaskTex, hsr_uv(uv, _MaskTex_ST, _MaskSpeed.xy, TIME, hsr_mask_clamp),
			dx * _MaskTex_ST.xy, dy * _MaskTex_ST.xy), _MaskChannel);
	vec3 color = _MainColor.rgb * _MainColorScale * COLOR.rgb * hsr_tint.rgb * hsr_intensity;
	float alpha = hsr_channel(texel, _MainChannel) * mask * _MainColor.a
			* COLOR.a * hsr_tint.a;
	vec4 result = hsr_blend(color, alpha, _DstBlend);
	ALBEDO = result.rgb;
	ALPHA = result.a;
}
