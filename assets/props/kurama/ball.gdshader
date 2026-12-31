shader_type spatial;
render_mode unshaded;
// Kurama's two balls: a round ball that lights itself, with slow swirls and a thin rim at its edge.

uniform vec3 deep : source_color = vec3(0.02, 0.01, 0.03);
uniform vec3 swirl : source_color = vec3(0.1, 0.04, 0.16);
uniform vec3 rim : source_color = vec3(0.45, 0.2, 0.7);
uniform float glow = 1.0; // above 1 the ball blooms
uniform float swirl_sharpness : hint_range(0.5, 8.0) = 2.0;
uniform float rim_width : hint_range(1.0, 12.0) = 5.0; // higher is thinner
uniform float speed = 0.25;
uniform float shine : hint_range(0.0, 1.0) = 0.0; // a soft highlight up on the left

varying vec3 at;

float grain(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float low = mix(mix(grain(i), grain(i + vec3(1, 0, 0)), f.x), mix(grain(i + vec3(0, 1, 0)), grain(i + vec3(1, 1, 0)), f.x), f.y);
	float high = mix(mix(grain(i + vec3(0, 0, 1)), grain(i + vec3(1, 0, 1)), f.x), mix(grain(i + vec3(0, 1, 1)), grain(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(low, high, f.z);
}

void vertex() {
	at = normalize(VERTEX);
}

void fragment() {
	// turn the ball's middle further than its poles, so the noise is drawn out into swirls
	float turn = TIME * speed + at.y * 2.6;
	vec3 p = vec3(at.x * cos(turn) - at.z * sin(turn), at.y * 1.8, at.x * sin(turn) + at.z * cos(turn));
	float bend = noise(p * 2.0 + TIME * speed * 0.5);
	float band = noise(p * 2.6 + bend * 2.4);
	band = pow(smoothstep(0.25, 0.85, band), swirl_sharpness);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_width);
	float spot = pow(max(dot(NORMAL, normalize(vec3(-0.45, 0.6, 0.66))), 0.0), 18.0) * shine;
	ALBEDO = (mix(deep, swirl, band) + rim * (edge + spot)) * glow;
}
