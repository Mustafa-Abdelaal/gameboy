shader_type canvas_item;
// What is behind a pop-up, blurred and tinted: the world stays in sight (PopSheet). `amount` grows from 0 to 1.

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform float amount = 0.0;
uniform float level = 3.5;
uniform float spread = 6.0;  // pixels between the nine points
uniform vec4 tint : source_color = vec4(0.05, 0.05, 0.1, 1.0);
uniform float mix_share = 0.45;

void fragment() {
	vec3 sum = vec3(0.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			sum += textureLod(screen, SCREEN_UV + vec2(float(x), float(y)) * spread * SCREEN_PIXEL_SIZE, level * amount).rgb;
		}
	}
	COLOR = vec4(mix(sum / 9.0, tint.rgb, mix_share * amount), 1.0);
}
