shader_type spatial;
// The glare of the swords landing: a white heart low in the picture and rays of light fanning out of it, blue, later orange.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float t;
uniform float strength;
uniform float warmth;
uniform vec2 heart = vec2(0.0, -0.3);
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 cold : source_color = vec3(0.0, 0.5, 1.0);
uniform vec3 orange : source_color = vec3(1.0, 0.4, 0.06);

varying vec2 ndc;

void vertex() {
	ndc = VERTEX.xy * 2.0;
	POSITION = vec4(ndc, 1.0, 1.0);
}

void fragment() {
	vec2 way = (ndc - heart) * vec2(1.6, 1.0);
	float far = length(way);
	vec2 spoke = way / max(far, 0.001);
	float ray = textureLod(noise, spoke * 0.55 + vec2(t * 0.05, far * 0.02), 1.0).r;
	float fine = textureLod(noise, spoke * 1.3 + vec2(0.4, t * 0.07), 1.0).r;
	float rays = smoothstep(0.42, 0.72, ray * 0.7 + fine * 0.3);
	float reach = strength * 2.6;
	float fade = 1.0 - smoothstep(reach * 0.25, max(reach, 0.01), far);
	float low = smoothstep(-0.75, -0.1, spoke.y);
	float white = 1.0 - smoothstep(strength * 0.35, strength * 1.05 + 0.02, far * (1.25 - rays * 0.5));
	vec3 side = mix(cold, orange, warmth * smoothstep(0.25, 0.8, abs(spoke.x)));
	vec3 color = side * (0.35 + rays * 1.2) + vec3(0.6, 0.9, 1.0) * rays * rays * 0.7 * (1.0 - warmth);
	float cover = clamp(fade * (0.35 + rays * 0.65) * low * min(strength * 1.6, 1.0), 0.0, 1.0);
	white *= min(strength * 2.0, 1.0);
	ALBEDO = color * cover * (1.0 - white) + vec3(1.35) * white;
	ALPHA = clamp(cover * 0.9 + white, 0.0, 1.0);
}
