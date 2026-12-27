shader_type spatial;
render_mode unshaded, cull_front, blend_mix, fog_disabled, shadows_disabled;
// The inside of a big ball round the thrower: deep sky with still stars (ThrownBlades).
uniform vec3 top_color : source_color;
uniform vec3 low_color : source_color;
uniform vec3 floor_color : source_color;
uniform float stars = 0.6;
uniform float alpha = 1.0;
varying vec3 way;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }

void vertex() { way = normalize(VERTEX); }

void fragment() {
	float h = way.y;
	vec3 c = h > 0.0 ? mix(low_color, top_color, pow(h, 0.5)) : mix(low_color, floor_color, pow(-h, 0.4));
	vec3 cell = floor(way * 260.0);
	c += vec3(0.6, 0.75, 1.0) * step(0.997, hash(cell)) * stars;
	ALBEDO = c;
	ALPHA = alpha;
}
