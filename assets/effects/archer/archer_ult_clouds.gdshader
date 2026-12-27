shader_type spatial;
// The bright puffy clouds behind Archer as his arm comes down: Star Rail's cloud picture, a few large ones, over the storm sky.
// Fills the picture, as far away as `metres`, so the gears stay in front.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float t;
uniform sampler2D clouds : filter_linear_mipmap;
uniform float metres = 112.0;
uniform vec3 shade : source_color = vec3(0.32, 0.17, 0.2);
uniform vec3 middle : source_color = vec3(0.86, 0.4, 0.2);
uniform vec3 lit : source_color = vec3(1.0, 0.86, 0.66);
uniform float drift = 0.012;
uniform vec4 places[6];   // x, y of the middle, width, height in shares of the picture
uniform vec3 kinds[6];    // 0 = the flat pair, 1 = the tall one; how bright; how solid

varying vec2 ndc;

void vertex() {
	ndc = VERTEX.xy * 2.0;
	vec4 clip = PROJECTION_MATRIX * vec4(0.0, 0.0, -metres, 1.0);
	POSITION = vec4(ndc, clip.z / clip.w, 1.0);
}

void fragment() {
	vec2 at = vec2(ndc.x, -ndc.y) * 0.5 + 0.5;
	vec4 sum = vec4(0.0);
	for (int i = 0; i < 6; i++) {
		vec2 p = (at + vec2(t * drift * (1.0 + float(i) * 0.3), 0.0) - places[i].xy) / places[i].zw + 0.5;
		if (p.x < 0.0 || p.x > 1.0 || p.y < 0.0 || p.y > 1.0) {
			continue;
		}
		vec2 both = textureLod(clouds, p, 0.0).rg;
		float v = mix(both.r, both.g, kinds[i].x);
		float a = smoothstep(0.03, 0.3, v) * kinds[i].z;
		float light = clamp(v * kinds[i].y, 0.0, 1.0);
		vec3 c = mix(mix(shade, middle, smoothstep(0.1, 0.5, light)), lit * 1.25, smoothstep(0.45, 0.95, light));
		sum = vec4(mix(sum.rgb, c, a), max(sum.a, a));
	}
	ALBEDO = sum.rgb;
	ALPHA = sum.a;
}
