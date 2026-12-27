shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, blend_mix, depth_draw_never;
// The soft bank of pale smoke behind and above the breaking wall. UV: x across (0 to 1), y up (0 = floor).
uniform sampler2D puff : filter_linear_mipmap, repeat_enable;
uniform sampler2D petals : filter_linear_mipmap, repeat_enable;
uniform vec3 colour_smoke : source_color;
uniform vec3 colour_smoke_shade : source_color;
uniform vec3 colour_orange : source_color;
uniform float width = 30.0;
uniform float height = 12.0;
uniform float seed = 0.0;
uniform float amount = 0.0;
uniform float time_s = 0.0;

void vertex() {
	VERTEX = vec3((UV.x - 0.5) * width, UV.y * height, 0.0);
}

void fragment() {
	vec2 m = vec2((UV.x - 0.5) * width, UV.y * height);
	vec2 warp = texture(petals, m / 14.0 + vec2(seed, -time_s * 0.15)).gg - 0.5;
	vec4 p = texture(puff, vec2(m.x / 17.0 + seed, -m.y / 8.5 + time_s * 0.16) + warp * 0.1);
	float x = abs(UV.x * 2.0 - 1.0);
	float cover = p.r * 0.9 + 0.55 - UV.y * 1.25 - smoothstep(0.45, 1.0, x) * 1.5;
	float alpha = smoothstep(0.1, 0.55, cover) * smoothstep(0.0, 0.16, UV.y) * amount;
	if (alpha < 0.01) {
		discard;
	}
	vec3 c = mix(colour_smoke_shade, colour_smoke, smoothstep(0.2, 0.85, p.g));
	// The fire below lights its underside.
	ALBEDO = mix(c, colour_orange, (1.0 - smoothstep(0.05, 0.65, UV.y)) * 0.55);
	ALPHA = alpha;
}
