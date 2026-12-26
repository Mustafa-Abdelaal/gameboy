// The few calm colours of Madara's fire, shared by its wall, jet and small flames.
// Heat: below 0.2 a dark orange gap, 0.36 the orange base, 0.6 a golden lobe, 0.9 its pale inside, above 1 white.
uniform sampler2D licks : filter_linear_mipmap, repeat_enable;
uniform vec3 colour_core : source_color;
uniform vec3 colour_yellow : source_color;
uniform vec3 colour_orange : source_color;
uniform vec3 colour_deep : source_color;
uniform float glow_gain = 1.1;
uniform float time_s = 0.0;

vec3 fire_colour(float heat) {
	vec3 c = mix(colour_deep, colour_orange, smoothstep(0.16, 0.3, heat));
	c = mix(c, colour_yellow, smoothstep(0.44, 0.54, heat));
	c = mix(c, colour_core * glow_gain, smoothstep(0.6, 0.95, heat));
	return mix(c, vec3(1.7, 1.55, 1.15), smoothstep(1.0, 1.2, heat));
}
