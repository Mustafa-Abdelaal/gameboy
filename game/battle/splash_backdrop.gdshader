shader_type canvas_item;
// The picture drawn so far (the battle, the HUD) blurred, dimmed and tinted, fading in with `amount`.
// Every number comes from the SplashCardLook through SplashCard.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float amount = 0.0;
uniform float blur = 3.0;
uniform float dim = 0.8;
uniform vec4 tint : source_color = vec4(1.0);
uniform float vignette = 0.5;

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * exp2(blur) * 0.5;
	vec3 sum = textureLod(screen_tex, SCREEN_UV, blur).rgb * 2.0;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785398;
		sum += textureLod(screen_tex, SCREEN_UV + vec2(cos(a), sin(a)) * px, blur).rgb;
	}
	vec3 blurred = sum / 10.0;
	float corner = length(SCREEN_UV - vec2(0.5)) * 1.4142;
	vec3 shaded = blurred * (1.0 - dim) * tint.rgb * (1.0 - vignette * corner * corner);
	vec3 orig = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
	COLOR = vec4(mix(orig, shaded, amount), 1.0);
}
