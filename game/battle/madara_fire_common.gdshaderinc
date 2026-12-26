// The hard colour bands of Madara's fire, shared by its wall, jet and small flames.
uniform sampler2D licks : filter_linear_mipmap, repeat_enable;
uniform vec3 colour_core : source_color;
uniform vec3 colour_yellow : source_color;
uniform vec3 colour_orange : source_color;
uniform vec3 colour_deep : source_color;
uniform vec3 colour_edge : source_color;
uniform float glow_gain = 1.25;
uniform float time_s = 0.0;

float band(float at, float v) {
	float soft = max(fwidth(v), 0.008);
	return smoothstep(at - soft, at + soft, v);
}

vec3 fire_colour(float heat) {
	vec3 c = colour_deep;
	c = mix(c, colour_orange, band(0.34, heat));
	c = mix(c, colour_yellow * mix(1.0, glow_gain, 0.4), band(0.72, heat));
	c = mix(c, colour_core * glow_gain, band(1.04, heat));
	return c;
}
