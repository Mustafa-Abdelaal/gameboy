shader_type canvas_item;
// Jagged black streaks with a red edge, shooting out of `origin` like cracks. Each streak has its own
// angle and length (a hash of its number); `amount` grows them out from the root. Normal blending.
// Every number comes from the SplashCardLook through SplashCard.
uniform float amount = 0.0;
uniform float aspect = 1.7778;
uniform vec2 origin = vec2(0.4, 0.62);
uniform float count = 14.0;
uniform float length_max = 0.9;
uniform float width = 0.35;
uniform float jag = 0.08;
uniform vec4 black : source_color = vec4(0.02, 0.0, 0.04, 1.0);
uniform vec4 red : source_color = vec4(0.95, 0.08, 0.2, 1.0);
uniform float alpha = 0.9;

float hash(float n) {
	return fract(sin(n * 91.345 + 7.13) * 43758.5453);
}

void fragment() {
	vec2 p = (UV - origin) * vec2(aspect, 1.0);
	float r = length(p);
	float a = atan(p.y, p.x) / 6.2831853 + 0.5; // 0..1 around
	float cell = floor(a * count);
	float best = 0.0;
	float edge = 0.0;
	for (int k = -1; k <= 1; k++) {
		float c = cell + float(k);
		float id = mod(c + count, count);
		float centre = (c + 0.5 + (hash(id) - 0.5) * 0.7) / count;
		float len = length_max * (0.25 + 0.75 * hash(id + 11.0)) * amount;
		float da = (a - centre) * 6.2831853;
		float along = r * cos(da);
		float perp = r * sin(da) + (sin(along * 38.0 + id * 5.0) + 0.4 * sin(along * 91.0 + id)) * jag * min(along * 3.0, 1.0);
		float half_w = width * clamp(1.0 - along / max(len, 0.001), 0.0, 1.0);
		float inside = step(0.0, along) * step(along, len) * step(abs(perp), half_w);
		best = max(best, inside);
		edge = max(edge, inside * step(half_w * 0.45, abs(perp)));
	}
	vec3 col = mix(black.rgb, red.rgb, edge);
	COLOR = vec4(col, best * alpha);
}
