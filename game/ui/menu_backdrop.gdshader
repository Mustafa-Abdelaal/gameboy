shader_type canvas_item;
// The sky behind every menu: dark from top to bottom, a soft light on the hero's side and three rows of
// leaning bands that drift at different speeds. All values come from content/ui/ui_style.tres.

uniform vec4 top_color : source_color;
uniform vec4 bottom_color : source_color;
uniform vec4 tint_color : source_color;
uniform float aspect = 1.78;
uniform float slant = 0.28;
uniform vec2 glow_at = vec2(0.72, 0.42);
uniform float glow_strength = 0.4;
uniform float glow_tightness = 2.2;
uniform float band_strength = 0.1;
uniform float band_speed = 0.01;
uniform float push = 0.0;

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
}

void fragment() {
	vec3 sky = mix(top_color.rgb, bottom_color.rgb, UV.y);
	vec2 spot = vec2(UV.x * aspect, UV.y);
	float away = distance(spot, vec2(glow_at.x * aspect, glow_at.y));
	float light = exp(-away * away * glow_tightness);
	sky += tint_color.rgb * glow_strength * light;
	float along = spot.x + UV.y * slant;
	for (int i = 0; i < 3; i++) {
		float layer = float(i);
		float place = fract(along * (0.55 + layer * 0.38) + layer * 0.31 - TIME * band_speed * (1.0 + layer * 0.8) + push * (0.4 + layer * 0.5));
		float wide = 0.42 - layer * 0.14;
		float band = smoothstep(0.0, 0.004, place) * (1.0 - smoothstep(wide, wide + 0.004, place));
		sky += tint_color.rgb * band * band_strength * (0.35 + light) * (0.6 + 0.4 * place / wide);
	}
	sky += grain(FRAGCOORD.xy) / 160.0; // hides the steps of a dark, slow colour change
	COLOR = vec4(sky, 1.0);
}
