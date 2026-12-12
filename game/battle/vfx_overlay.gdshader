shader_type canvas_item;
// Full-screen anime overlay: a dark vignette with a clear spotlight around `center`,
// plus radial speed lines. `amount` fades everything in and out. Presentation only.

uniform vec2 center = vec2(0.5, 0.5);
uniform vec4 dim_color : source_color = vec4(0.0, 0.0, 0.0, 0.6);
uniform float spot_radius = 0.3;
uniform float spot_soft = 0.2;
uniform vec4 line_color : source_color = vec4(1.0);
uniform float line_count = 60.0;
uniform float line_alpha = 0.0;
uniform float line_inner = 0.18;
uniform float amount = 0.0;
uniform float t = 0.0;
uniform vec4 tint_color : source_color = vec4(0.0);
uniform float tint_amount = 0.0;

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void fragment() {
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 d = UV - center;
	d.x *= aspect;
	float r = length(d);
	float dim = smoothstep(spot_radius, spot_radius + spot_soft, r) * dim_color.a;
	float a = atan(d.y, d.x) / 6.2831853 + 0.5;
	float id = floor(a * line_count);
	float f = fract(a * line_count);
	float width = 0.05 + 0.3 * hash(id);
	float flick = step(0.35, hash(id + floor(t * 24.0)));
	float line = step(abs(f - 0.5), width * 0.5) * flick;
	// Lines fade in away from the spotlight.
	float taper = smoothstep(line_inner, line_inner + 0.45, r);
	line *= taper * line_alpha;
	vec3 line_col = mix(line_color.rgb, tint_color.rgb, step(0.6, hash(id + 7.0)) * tint_amount);
	vec3 dim_col = mix(dim_color.rgb, tint_color.rgb * 0.35, tint_amount * smoothstep(spot_radius, spot_radius + spot_soft + 0.3, r));
	vec3 col = mix(dim_col, line_col, clamp(line / max(line + dim, 0.001), 0.0, 1.0));
	float alpha = clamp(dim + line, 0.0, 1.0) * amount;
	COLOR = vec4(col, alpha);
}
