shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
// An upright light pillar on a tube (SceneFxLayer shape COLUMN): soft at its sides, fading out toward
// the top. Every number comes from the layer data; only `progress` and `strength` change per spawn.

instance uniform float progress = 0.0;
instance uniform float strength = 1.0;
uniform vec4 color_start : source_color = vec4(1.0);
uniform vec4 color_end : source_color = vec4(1.0);
uniform float color_mix_from = 0.5;
uniform float fade_in_end = 0.2;
uniform float hold_until = 1.0;
uniform float brightness = 1.0;
uniform float edge_soft = 0.5;
uniform float fade_from = 0.4;

varying float height;

void vertex() {
	height = VERTEX.y + 0.5;
}

void fragment() {
	float side = smoothstep(0.0, max(edge_soft, 0.001), abs(dot(normalize(NORMAL), normalize(VIEW))));
	float top = 1.0 - smoothstep(min(fade_from, 0.999), 1.0, height);
	float fade_in = clamp(progress / max(fade_in_end, 0.001), 0.0, 1.0);
	float fade_out = 1.0 - clamp((progress - hold_until) / max(1.0 - hold_until, 0.001), 0.0, 1.0);
	float mixv = clamp((progress - color_mix_from) / max(1.0 - color_mix_from, 0.001), 0.0, 1.0);
	ALBEDO = mix(color_start.rgb, color_end.rgb, mixv) * brightness;
	ALPHA = clamp(side * side * top * fade_in * fade_out * mix(color_start.a, color_end.a, mixv), 0.0, 1.0) * strength;
}
