// Shared by the gravity_fx shaders. GravityFx drives the three instance uniforms of every layer.
instance uniform float fx_progress = 0.5;
instance uniform float fx_age = 0.0;
instance uniform float fx_fade = 1.0;

float gfx_hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float gfx_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(gfx_hash(i), gfx_hash(i + vec2(1.0, 0.0)), f.x),
			mix(gfx_hash(i + vec2(0.0, 1.0)), gfx_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Value noise that wraps in x after `period` cells: for angles around a circle.
float gfx_ring_noise(vec2 p, float period) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, period);
	float x1 = mod(i.x + 1.0, period);
	return mix(mix(gfx_hash(vec2(x0, i.y)), gfx_hash(vec2(x1, i.y)), f.x),
			mix(gfx_hash(vec2(x0, i.y + 1.0)), gfx_hash(vec2(x1, i.y + 1.0)), f.x), f.y);
}
