shader_type canvas_item;
// F04 sketch: one full-screen pass for the cinematic screen effects that read the finished picture.
// Order inside the pass is fixed: radial blur -> colour drain -> dim -> invert -> flash tint.
// Put it on a ColorRect on a CanvasLayer above the 3D world and under the HUD and cut-in panels.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec2 center = vec2(0.5, 0.5);      // screen point the blur and drain grow from (0..1)
uniform float blur = 0.0;                  // radial blur length as a share of the distance to center (0..0.3)
uniform float blur_start = 0.1;            // no blur inside this radius (Star Rail's BlurStart)
uniform float blur_feather = 0.2;          // blur grows to full over this distance (Star Rail's BlurFeather)
uniform int samples = 8;                   // taps along the blur line (Star Rail uses 4 most often, up to 10)
uniform float drain = 0.0;                 // 0 = full colour, 1 = grey outside the clear circle
uniform float drain_radius = 0.0;          // clear circle radius; animate it to wipe the drain in or out
uniform float drain_feather = 0.08;
uniform vec4 drain_tint : source_color = vec4(1.0);  // grey is multiplied by this (red for a blood drain)
uniform float dim = 1.0;                   // brightness multiplier (Star Rail's GlobalMainIntensity, 0.1..1)
uniform float invert = 0.0;                // 1 = negative image (impact-frame style), use for 1 to 2 frames
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);  // colour over everything, alpha = strength

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - center;
	float r = length(d * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0));
	vec3 col = vec3(0.0);
	float w = blur * smoothstep(blur_start, blur_start + blur_feather, r);
	for (int i = 0; i < samples; i++) {
		float k = float(i) / float(max(samples - 1, 1));
		col += textureLod(screen_tex, uv - d * w * k, 0.0).rgb;
	}
	col /= float(samples);
	float grey = dot(col, vec3(0.2126, 0.7152, 0.0722));
	float outside = smoothstep(drain_radius, drain_radius + drain_feather, r);
	col = mix(col, grey * drain_tint.rgb, drain * outside);
	col *= dim;
	col = mix(col, 1.0 - col, invert);
	col = mix(col, flash.rgb, flash.a);
	COLOR = vec4(col, 1.0);
}
