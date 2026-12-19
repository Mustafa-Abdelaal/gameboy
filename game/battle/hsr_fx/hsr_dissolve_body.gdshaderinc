// The dissolve both dissolve shaders share: a texture, wobbled by noise, eaten away by a threshold.

#include "res://game/battle/hsr_fx/hsr_common.gdshaderinc"

uniform sampler2D _MainTex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 _MainTex_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform sampler2D _DisTex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 _DisTex_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform sampler2D _NoiseTex : hint_default_transparent, filter_linear_mipmap, repeat_enable;
uniform vec4 _NoiseTex_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform sampler2D _MaskTex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 _MaskTex_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 _MainChannel = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec4 _MainChannelRGB = vec4(0.0);
uniform vec4 _MaskChannel = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec4 _MidColor = vec4(1.0);
uniform float _Mid = 0.0;
uniform float _DisTexG = 0.0;
uniform vec4 _MainSpeed = vec4(0.0, 0.0, 1.0, 0.0);
uniform vec4 _DisRSpeed = vec4(0.0);
uniform vec4 _DisGSpeed = vec4(0.0);
uniform vec4 _NoiseSpeed = vec4(0.0);
uniform vec4 _SmoothStep = vec4(0.0);
uniform bool hsr_main_clamp = false;
uniform bool hsr_mask_clamp = false;
// 1 = a particle dissolves over its own life; 0 = only `hsr_dissolve` counts.
uniform float hsr_dissolve_from_life = 0.0;
// 0 = whole, 1 = gone. Stand-in for Unity's per-particle custom data on a plain mesh.
instance uniform float hsr_dissolve = 0.0;

// rgb = colour before the particle tint, a = coverage after mask and dissolve.
vec4 hsr_dissolve_surface(vec2 uv, float time, float life) {
	float n = hsr_noise(texture(_NoiseTex, hsr_uv(uv, _NoiseTex_ST, _NoiseSpeed.xy, time, false)));
	vec2 wobbled = uv + vec2(n * clamp(_NoiseSpeed.z, -1.0, 1.0));
	vec4 texel = texture(_MainTex, hsr_uv(wobbled, _MainTex_ST, _MainSpeed.xy, time, hsr_main_clamp));
	float shade = hsr_shade(texel, _MainChannelRGB);
	vec3 color = _MidColor.rgb;
	if (_Mid > 0.5) {
		color = mix(vec3(1.0), _MidColor.rgb, clamp(1.0 - abs(shade * 2.0 - 1.0), 0.0, 1.0));
	}
	color *= shade * hsr_boost(_MainSpeed.z);
	float pattern = texture(_DisTex, hsr_uv(wobbled, _DisTex_ST, _DisRSpeed.xy, time, false)).r;
	if (_DisTexG > 0.5) {
		pattern *= texture(_DisTex, hsr_uv(wobbled, _DisTex_ST, _DisGSpeed.xy, time, false)).g;
	}
	float amount = clamp(hsr_dissolve + life * hsr_dissolve_from_life, 0.0, 1.0);
	float soft = max(_SmoothStep.x, 0.02);
	float edge = amount * (1.0 + soft) - soft;
	float alpha = hsr_channel(texel, _MainChannel) * smoothstep(edge, edge + soft, pattern);
	alpha *= hsr_channel(texture(_MaskTex, hsr_uv(uv, _MaskTex_ST, vec2(0.0), 0.0, hsr_mask_clamp)), _MaskChannel);
	alpha *= _MidColor.a;
	return vec4(color, alpha);
}
