shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
// A flat ring (shock ripple) on a quad. Every number comes from the SceneFxLayer data through
// material uniforms; only `progress` (0 to 1 of the layer's life) changes per spawn, as an
// instance uniform, so every spawn shares one material and one pipeline.

instance uniform float progress = 0.0;
// 1 = full brightness; below 1 when the player switched screen flashes off (set per spawn, never on the shared material).
instance uniform float strength = 1.0;
// Radians the pattern has turned (the polygon and its wobble turn inside the quad, so it works billboarded too).
instance uniform float spin = 0.0;
// 0 = a circle, 3 or more = a polygon with its corners on the radius.
uniform int sides = 0;
uniform vec4 color_start : source_color = vec4(1.0);
uniform vec4 color_end : source_color = vec4(1.0);
uniform float color_mix_from = 0.5;
uniform float fade_in_end = 0.5;
uniform float hold_until = 1.0;
uniform float brightness = 1.0;
uniform float band_width = 0.2;
uniform float edge_soft = 0.1;
uniform float noise_amount = 0.3;
uniform float noise_scale = 4.0;
uniform float noise_speed = 1.0;
uniform bool billboard = false;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	if (billboard) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
				vec4(normalize(cross(INV_VIEW_MATRIX[1].xyz, INV_VIEW_MATRIX[2].xyz)) * length(MODEL_MATRIX[0].xyz), 0.0),
				INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz),
				INV_VIEW_MATRIX[2] * length(MODEL_MATRIX[2].xyz),
				MODEL_MATRIX[3]);
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x) + spin;
	if (sides >= 3) {
		float sector = TAU / float(sides);
		r *= cos(mod(ang, sector) - sector * 0.5) / cos(sector * 0.5);
	}
	float inner = 1.0 - band_width;
	float soft = max(edge_soft, 0.001);
	float ring = smoothstep(inner - soft, inner, r) * (1.0 - smoothstep(1.0 - soft, 1.0, r));
	float n = vnoise(vec2(ang * noise_scale, r * noise_scale + progress * noise_speed * 4.0));
	ring *= mix(1.0, n * 1.6, noise_amount);
	float fade_in = clamp(progress / max(fade_in_end, 0.001), 0.0, 1.0);
	float fade_out = 1.0 - clamp((progress - hold_until) / max(1.0 - hold_until, 0.001), 0.0, 1.0);
	float mixv = clamp((progress - color_mix_from) / max(1.0 - color_mix_from, 0.001), 0.0, 1.0);
	vec3 col = mix(color_start.rgb, color_end.rgb, mixv);
	ALBEDO = col * brightness;
	ALPHA = clamp(ring * fade_in * fade_out * mix(color_start.a, color_end.a, mixv), 0.0, 1.0) * strength;
}
