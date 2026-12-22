// The body of the two mask shaders (scene_fx_mask: added as light, scene_fx_mask_blend: laid over the
// picture). One channel of a packed texture is the shape; the colour comes from the SceneFxLayer data
// through material uniforms. Only `progress`, `strength` and `spin` change per spawn, as instance
// uniforms, so every spawn shares one material and one pipeline.

instance uniform float progress = 0.0;
instance uniform float strength = 1.0;
instance uniform float spin = 0.0;
uniform sampler2D mask : source_color, filter_linear_mipmap, repeat_disable;
// The same texture again, set only on layers that scroll or tile it (the lookup must wrap around).
uniform sampler2D mask_wrap : source_color, filter_linear_mipmap, repeat_enable;
uniform bool scrolled = false;
uniform vec2 scroll_total = vec2(0.0); // texture widths slid over the whole life
uniform vec2 tiles = vec2(1.0);
uniform vec2 scroll_from = vec2(0.0);
// Faint leftovers in a packed channel are dropped, or the quad shows as a thin square.
const float BLACK_LEVEL = 0.05;
uniform int channel = 0;
uniform vec4 color_start : source_color = vec4(1.0);
uniform vec4 color_end : source_color = vec4(1.0);
uniform float color_mix_from = 0.0;
uniform float brightness = 1.0;
uniform bool billboard = false;
uniform float roll = 0.0;
// Off for particles: they fade by their own colour ramp.
uniform bool timed = true;
uniform float fade_in_end = 0.2;
uniform float hold_until = 0.2;
uniform bool erode = false;
uniform sampler2D erode_noise : filter_linear_mipmap, repeat_enable;
uniform float erode_from = 0.3;
// Share of the radius that fades toward the edge (0 = off): a square card reads as a soft round one.
uniform float edge_fade = 0.0;

void vertex() {
	if (billboard) {
		float a = -(roll + spin);
		VERTEX.xy = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy;
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
				vec4(normalize(cross(INV_VIEW_MATRIX[1].xyz, INV_VIEW_MATRIX[2].xyz)) * length(MODEL_MATRIX[0].xyz), 0.0),
				INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz),
				INV_VIEW_MATRIX[2] * length(MODEL_MATRIX[2].xyz),
				MODEL_MATRIX[3]);
	}
}

void fragment() {
	// The mask channel is data, not a colour: undo the sRGB decode of the sampler for red, green and blue.
	vec4 t = scrolled ? texture(mask_wrap, UV * tiles + scroll_from + scroll_total * progress) : texture(mask, UV);
	float shape = channel == 3 ? t.a : pow(t[channel], 1.0 / 2.2);
	shape = clamp((shape - BLACK_LEVEL) / (1.0 - BLACK_LEVEL), 0.0, 1.0);
	if (edge_fade > 0.0) {
		shape *= 1.0 - smoothstep(1.0 - edge_fade, 1.0, length(UV * 2.0 - 1.0));
	}
	float fade = 1.0;
	float mixv = 0.0;
	if (timed) {
		float fade_in = fade_in_end > 0.0 ? clamp(progress / fade_in_end, 0.0, 1.0) : 1.0;
		float fade_out = 1.0 - clamp((progress - hold_until) / max(1.0 - hold_until, 0.001), 0.0, 1.0);
		fade = fade_in * fade_out;
		mixv = clamp((progress - color_mix_from) / max(1.0 - color_mix_from, 0.001), 0.0, 1.0);
		if (erode) {
			float cut = clamp((progress - erode_from) / max(1.0 - erode_from, 0.001), 0.0, 1.0) * 1.2;
			shape *= smoothstep(cut - 0.2, cut, texture(erode_noise, UV).r);
		}
	}
	vec4 tint = mix(color_start, color_end, mixv) * COLOR;
	ALBEDO = tint.rgb * brightness;
	ALPHA = clamp(shape * fade * tint.a, 0.0, 1.0) * strength;
}
