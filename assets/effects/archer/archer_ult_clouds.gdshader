shader_type spatial;
// The bright puffy clouds behind Archer as his arm comes down: Star Rail's cloud picture, a few large ones, over the storm sky.
// Fills the picture, as far away as `metres`, so the gears stay in front.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float t;
uniform sampler2D clouds : filter_linear_mipmap;
uniform float metres = 45.0;
uniform vec3 shade : source_color = vec3(0.32, 0.19, 0.21);
uniform vec3 middle : source_color = vec3(0.74, 0.38, 0.27);
uniform vec3 lit : source_color = vec3(1.0, 0.72, 0.42);
uniform float drift = 0.012;
uniform vec3 glow : source_color = vec3(1.0, 0.55, 0.08);
uniform vec2 glow_at = vec2(0.12, 0.42);
uniform vec4 places[6];   // x, y of the middle, width, height in shares of the picture
uniform vec3 kinds[6];    // 0 = the flat pair, 1 = the tall one; how bright; how solid

varying vec2 ndc;

void vertex() {
	ndc = VERTEX.xy * 2.0;
	vec4 clip = PROJECTION_MATRIX * vec4(0.0, 0.0, -metres, 1.0);
	POSITION = vec4(ndc, clip.z / clip.w, 1.0);
}

void fragment() {
	vec2 at = SCREEN_UV;
	// the soft dusk behind them, warm where the light stands on the left, dark to the upper right
	float warm = exp(-3.0 * dot(at - glow_at, at - glow_at));
	vec4 sum = vec4(mix(shade * mix(1.0, 0.45, smoothstep(0.55, 1.1, at.x + 0.4 - at.y)), middle, warm), 0.9);
	for (int i = 0; i < 6; i++) {
		vec2 p = (at + vec2(t * drift * (1.0 + float(i) * 0.3), 0.0) - places[i].xy) / places[i].zw + 0.5;
		if (p.x < 0.0 || p.x > 1.0 || p.y < 0.0 || p.y > 1.0) {
			continue;
		}
		vec2 both = textureLod(clouds, p, 2.0).rg;
		float v = mix(both.r, both.g, kinds[i].x);
		float a = smoothstep(0.0, 0.55, v) * kinds[i].z;
		float light = clamp(v * kinds[i].y, 0.0, 1.0);
		vec3 c = mix(mix(shade, middle, smoothstep(0.0, 0.7, light)), lit * 1.25, smoothstep(0.4, 1.1, light));
		sum = vec4(mix(sum.rgb, c, a), max(sum.a, a));
	}
	// away from the light the dusk is grey, not red
	float grey = smoothstep(0.35, 0.9, at.x) * 0.75;
	sum.rgb = mix(sum.rgb, dot(sum.rgb, vec3(0.4, 0.45, 0.15)) * vec3(0.95, 0.86, 0.98), grey);
	ALBEDO = sum.rgb + glow * exp(-14.0 * dot(at - glow_at, at - glow_at)) * 1.6;
	ALPHA = sum.a;
}
