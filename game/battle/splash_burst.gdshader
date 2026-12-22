shader_type canvas_item;
render_mode blend_add;
// Swirling ribbons (up to three sets, each its own colour, arm count, twist and turning speed) around
// `centre`, with a soft glow in the middle. Added to what is under it. Every number comes from the
// SplashCardLook through SplashCard.
uniform float amount = 0.0;
uniform float time = 0.0;
uniform float aspect = 1.7778;
uniform vec2 centre = vec2(0.5);
uniform vec4 col0 : source_color = vec4(0.15, 0.35, 1.0, 1.0);
uniform vec4 col1 : source_color = vec4(0.85, 0.93, 1.0, 1.0);
uniform vec4 col2 : source_color = vec4(0.35, 0.12, 0.7, 1.0);
uniform vec3 arms = vec3(3.0, 5.0, 4.0);
uniform vec3 swirl = vec3(1.4, -1.0, 1.9);
uniform vec3 speed = vec3(0.9, -0.6, 0.4);
uniform vec3 on = vec3(1.0);
uniform float sharp = 5.0;
uniform float strength = 1.3;
uniform float inner = 0.1;
uniform float outer = 1.0;
uniform float core = 0.6;

float ribbon(float a, float lr, float n, float tw, float sp, float seed) {
	float ang = a + tw * lr - time * sp + seed;
	float wob = 0.5 + 0.5 * sin(lr * 7.0 + seed * 3.0 - time * 1.3);
	float band = 1.0 - abs(sin(ang * n * 0.5));
	return pow(clamp(band, 0.0, 1.0), sharp) * (0.55 + 0.45 * wob);
}

void fragment() {
	vec2 p = (UV - centre) * vec2(aspect, 1.0);
	float r = length(p);
	float a = atan(p.y, p.x);
	float lr = log(r + 0.08);
	float env = smoothstep(inner, inner + 0.2, r) * (1.0 - smoothstep(outer * 0.45, outer, r));
	vec3 rgb = vec3(0.0);
	rgb += col0.rgb * ribbon(a, lr, arms.x, swirl.x, speed.x, 0.0) * on.x;
	rgb += col1.rgb * ribbon(a, lr, arms.y, swirl.y, speed.y, 1.7) * on.y;
	rgb += col2.rgb * ribbon(a, lr, arms.z, swirl.z, speed.z, 3.1) * on.z;
	rgb *= env * strength;
	rgb += col0.rgb * core * exp(-r * r * 6.0) + col1.rgb * core * 0.5 * exp(-r * r * 22.0);
	COLOR = vec4(rgb * amount, 1.0);
}
