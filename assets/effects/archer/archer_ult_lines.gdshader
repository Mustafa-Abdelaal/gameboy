shader_type canvas_item;
// Speed lines that all run into the enemy, with an open middle so that he stays in view. White in the heart of a line, blue
// round it. Drawn over the scene, under the battle display.
render_mode blend_premul_alpha;

uniform float t;
uniform float strength = 0.0;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec2 middle = vec2(0.54, 0.74);
uniform float open = 0.3;    // the clear middle, in picture heights
uniform float air = 0.0;     // blue-grey light in the whole picture, strongest over the ground: every blow makes it jump
uniform vec3 air_color : source_color = vec3(0.07, 0.34, 0.58);
uniform vec3 white : source_color = vec3(0.5, 0.9, 1.0);
uniform vec3 blue : source_color = vec3(0.05, 0.45, 1.0);

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float ring_of_lines(float turn, float far, float count, float step_, float seed) {
	float cell = floor(turn * count);
	float a = hash(cell + seed + step_ * 17.0);
	float off = abs(fract(turn * count) - 0.5) * 2.0;
	float from = open + a * 0.55;              // where this line's point is
	float thin = smoothstep(from, from + 0.7, far) * mix(0.25, 0.8, hash(cell * 3.1 + seed));
	return step(0.45, hash(cell * 1.7 + seed + step_)) * (1.0 - smoothstep(thin * 0.5, thin + 0.001, off)) * smoothstep(from, from + 0.12, far);
}

void fragment() {
	vec2 at = (SCREEN_UV - middle) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float far = length(at);
	float turn = atan(at.y, at.x) / TAU + 0.5;
	float step_ = floor(t * 24.0);             // redrawn 24 times a second, like drawn lines
	float fine = ring_of_lines(turn, far, 150.0, step_, 3.0);
	float broad = ring_of_lines(turn, far, 60.0, step_, 9.0);
	float share = strength * smoothstep(open, open + 0.35, far);
	vec3 color = (white * fine * 0.8 + blue * broad * 0.6) * share;
	float low = air * mix(0.5, 1.0, exp(-pow(max(-at.y, 0.0) / 0.42, 2.0))) * mix(1.0, 0.6, smoothstep(0.2, 1.0, far));
	color += air_color * low;
	COLOR = vec4(color, clamp((fine * 0.6 + broad * 0.3) * share + low * 0.3, 0.0, 1.0));
}
