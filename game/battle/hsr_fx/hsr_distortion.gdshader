shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;
// Star Rail "Distortion": bends the picture behind it. Godot's screen copy holds solid things only,
// so give the material a negative render_priority: the other effects then draw on top of it.

#include "res://game/battle/hsr_fx/hsr_common.gdshaderinc"

uniform sampler2D hsr_screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D _DistortionTex : hint_default_transparent, filter_linear_mipmap, repeat_enable;
uniform vec4 _DistortionTex_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform sampler2D _MaskTex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 _MaskTex_ST = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 _MaskChannle = vec4(1.0, 0.0, 0.0, 0.0); // Star Rail's own spelling
uniform vec4 _TimeScale = vec4(0.0);                  // xy = scroll speed
uniform float _Distortion = 1.0;                      // 0 = a colour-grading material: draws nothing
uniform float _DistortionIntensity = 0.0;             // share of the screen
uniform float _MaskOn = 0.0;
uniform float hsr_distortion_scale = 0.1; // the material's number read raw tears the picture apart (guess)

void fragment() {
	if (_Distortion < 0.5 || hsr_culled(FRONT_FACING, _Cull)) {
		discard;
	}
	vec4 texel = texture(_DistortionTex, hsr_uv(UV, _DistortionTex_ST, _TimeScale.xy, TIME, false));
	float strength = COLOR.a * hsr_tint.a;
	if (_MaskOn > 0.5) {
		strength *= hsr_channel(texture(_MaskTex, hsr_uv(UV, _MaskTex_ST, vec2(0.0), 0.0, false)), _MaskChannle);
	}
	vec2 offset = (texel.rg - vec2(0.5 * texel.a)) * 2.0 * _DistortionIntensity
			* hsr_distortion_scale * hsr_intensity * strength;
	// Cover only the pixels that move, so the quad does not hide effects behind it.
	float cover = smoothstep(0.0, 0.002, length(offset));
	ALBEDO = textureLod(hsr_screen, SCREEN_UV + vec2(offset.x, -offset.y), 0.0).rgb * cover;
	ALPHA = cover;
}
