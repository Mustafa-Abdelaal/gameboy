shader_type canvas_item;
// A red/green/blue split of everything drawn under this layer (the 3D picture and the layers below):
// the red side of the picture slides one way, the blue side the other, the green stays. Several taps
// along the slide, weighted by colour, smear the edges into a spectrum instead of two ghost images.
// Every number comes from the ScreenFxLook through ScreenFx.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform float split = 0.0;          // share of the screen width
uniform float aspect = 1.7778;      // screen width over height
uniform vec2 direction = vec2(1.0, 0.0);
uniform vec2 centre = vec2(0.5);
uniform float radial = 0.0;
uniform float edge = 0.0;

const int TAPS = 9;

void fragment() {
	vec2 from_centre = (SCREEN_UV - centre) * vec2(aspect, 1.0);
	float dist = clamp(length(from_centre) * 1.6, 0.0, 1.0);
	vec2 away = length(from_centre) > 0.0001 ? normalize(from_centre) / vec2(aspect, 1.0) : vec2(0.0);
	vec2 dir = mix(direction, away * 1.0, radial);
	vec2 step_uv = dir * split * mix(1.0, dist, edge);
	vec3 sum = vec3(0.0);
	vec3 weight = vec3(0.0);
	for (int i = 0; i < TAPS; i++) {
		float k = float(i) / float(TAPS - 1) * 2.0 - 1.0; // -1 (blue side) to 1 (red side)
		vec3 w = vec3(smoothstep(-0.6, 1.0, k), 1.0 - abs(k), smoothstep(0.6, -1.0, k));
		sum += texture(screen_tex, SCREEN_UV + step_uv * k).rgb * w;
		weight += w;
	}
	COLOR = vec4(sum / weight, 1.0);
}
