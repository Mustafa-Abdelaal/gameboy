shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
// The light that goes up when the seal has stamped the storybook shut (storybook.tscn, "Pillar"). A tube: UV.y from the
// floor (0) to its top (1). Seen from the side its light lies in soft layers round a white-gold core; tongues of it
// rush upward and bend every layer. Colours are linear and add to what is behind.

instance uniform float grown : instance_index(0) = 0.0;   // 0 not there, 1 up to its top
instance uniform float gone : instance_index(1) = 0.0;    // 0 there, 1 thinned out to nothing

uniform vec3 core = vec3(2.6, 1.9, 1.0);
uniform vec3 body = vec3(1.5, 0.42, 0.07);
uniform vec3 edge = vec3(0.55, 0.03, 0.04);
uniform vec3 widths = vec3(0.24, 0.5, 0.86);  // of core, body and edge, as a share of the tube
uniform float rush = 26.0;                    // metres a second
uniform float tongue = 6.5;                   // metres long
uniform float bends = 0.3;                    // how far the tongues bend a layer

varying float up;
varying float wide;

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1, 0), vec2(127.1, 311.7)), dot(i + vec2(0, 1), vec2(127.1, 311.7)), dot(i + vec2(1, 1), vec2(127.1, 311.7)))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void vertex() {
	up = VERTEX.y * length(MODEL_MATRIX[1].xyz);
	wide = length(MODEL_MATRIX[0].xyz);
}

void fragment() {
	float across = normalize(NORMAL).x;  // -1 at its left edge, 1 at its right
	float rising = up - TIME * rush;
	float big = noise(vec2(across * 1.6 + 7.0, rising / tongue)) - 0.5;
	float small = noise(vec2(across * 5.0 + 31.0, rising / tongue * 1.9)) - 0.5;
	float x = abs(across + big * bends * 0.7) + (big + small * 0.8) * bends + gone * 0.9;
	float foot = 1.0 + 0.35 * exp(-up * 0.4);
	vec3 layer = smoothstep(widths * foot + vec3(0.13, 0.12, 0.12), widths * foot - vec3(0.10, 0.10, 0.34), vec3(x));
	float strands = 0.72 + 0.56 * noise(vec2(across * 9.0, rising / tongue * 0.6));
	vec3 light = edge * layer.z * strands + body * layer.y * strands + core * layer.x;
	float top = grown * 1.15;
	light *= smoothstep(top, top - 0.15, UV.y + small * 0.1) * smoothstep(1.0, 0.94, abs(across)) * (1.0 - gone);
	ALBEDO = light;
	DEPTH = up > 12.0 ? 1.0 : FRAGCOORD.z;  // high up it stands before the paper sky
}
