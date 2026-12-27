// The ribbon behind a swung blade (BladeRibbon). UV.x runs from the hand (0) to the tip (1), UV.y is the age (0 now, 1 gone),
// UV2.x the metres the tip has travelled: the threads and holes are read there, so they stay where the blade drew them;
// UV2.y the metres from here to the blade.
// COLOR: r how far it has broken apart, g how much of the blade's length still shows (it closes toward the tip), b how
// fast the blade was. Three flat tones: a razor edge on the tip's path, colour behind it, a dark torn inside.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

instance uniform float strength = 1.0;
instance uniform float heat = 1.0;
instance uniform float holes_at = 0.0;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 low;
uniform vec3 mid;
uniform vec3 high;
uniform vec2 threads = vec2(0.35, 2.5); // noise per metre travelled, and across the blade
uniform float edge = 0.04;  // width of the razor edge, share of the blade
uniform float lead = 0.2;   // metres behind the blade that are bright
uniform float run_in = 0.8; // metres until the ribbon is whole
uniform float body = 0.5;   // where the dark inside turns into the body colour
uniform float by_order = 0.4;
uniform float opacity = 1.0;
uniform float pull = 0.0;
uniform float soft = 0.0; // 0: every edge is cut like paper; above 0: edges melt over this share of the ribbon, like light

void vertex() {
	vec3 to_camera = CAMERA_POSITION_WORLD - VERTEX; // the points are places in the world
	VERTEX += normalize(to_camera) * pull;
}

float cut(float value, float at) {
	return clamp((value - at) / max(max(fwidth(value), soft), 0.0001) + 0.5, 0.0, 1.0);
}

void fragment() {
	float reach = max(COLOR.g, 0.001);
	float w = (UV.x - 1.0 + reach) / reach; // 0 the torn inside, 1 the tip
	vec2 at = vec2(UV2.x * threads.x, UV.x * threads.y) + vec2(holes_at, holes_at * 0.7);
	float n = texture(noise_tex, at).r * 0.65 + texture(noise_tex, at * vec2(0.6, 2.3) + 0.31).r * 0.35;
	float gone = max(max(COLOR.r, 1.0 - COLOR.b), 1.0 - UV2.x / max(run_in, 0.001));
	float alive = cut(w + (n - 0.5) * 0.5, 0.0) * cut(mix(n, w, by_order), gone * 1.02);
	float fine = 1.0 - UV.y;
	float razor = cut(UV.x, 1.0 - edge * (0.25 + 0.75 * fine));
	float front = cut(lead * COLOR.b * smoothstep(0.45, 0.15, UV.y) * (0.2 + 0.8 * w) * (0.4 + 1.2 * n), UV2.y) * cut(w + (n - 0.5) * 0.5, 0.62);
	vec3 col = mix(low, mid, cut(w + (n - 0.5) * 1.1, body));
	col = mix(col, high * heat, max(razor, front));
	ALBEDO = col;
	float melts = soft > 0.0 ? smoothstep(0.0, soft, 1.0 - UV.x) * smoothstep(0.0, soft, w) : 1.0; // no hard end at the tip or the hand
	ALPHA = alive * melts * opacity * strength;
}
