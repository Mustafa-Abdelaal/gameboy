shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// The thin white-hot jet from the mouth to the floor, flaring only at its end. UV: x around, y from the mouth (0) on.
uniform sampler2D petals : filter_linear_mipmap, repeat_enable;
uniform vec3 colour_core : source_color;
uniform vec3 colour_yellow : source_color;
uniform vec3 colour_orange : source_color;
uniform float time_s = 0.0;
uniform float len = 1.0;
uniform float root_radius = 0.05;
uniform float end_radius = 0.5;
uniform float erode = 0.0;

varying vec3 outward;

void vertex() {
	float a = UV.x * TAU;
	float wave = 1.0 + sin(UV.y * len * 4.0 - time_s * 45.0 + a * 2.0) * 0.22 * smoothstep(0.0, 0.3, UV.y);
	float r = mix(root_radius, end_radius, UV.y * 0.25 + 0.75 * pow(UV.y, 4.0)) * wave;
	VERTEX = vec3(cos(a) * r, sin(a) * r, UV.y * len);
	outward = (MODELVIEW_MATRIX * vec4(cos(a), sin(a), 0.0, 0.0)).xyz;
}

void fragment() {
	float streak = texture(petals, vec2(UV.x * 2.0, UV.y * len / 6.0 - time_s * 4.0)).g;
	float middle = abs(dot(normalize(outward), VIEW)) + (streak - 0.5) * 0.9 - UV.y * UV.y * 0.2;
	if (middle < 0.1 + erode * 1.3) {
		discard;
	}
	// White-hot down the middle inside a broad yellow and orange skin: a stream of fire, not a beam of light.
	vec3 c = mix(colour_orange, colour_yellow, smoothstep(0.42, 0.52, middle));
	ALBEDO = mix(c, vec3(1.0, 0.96, 0.82) * 2.6, smoothstep(0.7, 0.8, middle));
}
