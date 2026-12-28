shader_type spatial;
render_mode unshaded, fog_disabled, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// One ball of dust, smoke or fire of Madara's meteors, on a square that always faces the camera: drawn like the anime,
// soft layers from shade to light with a torn edge that thins out, and a hot middle for the fire. `seed` gives every ball its own shape.

uniform vec4 light_tone : source_color = vec4(0.72, 0.72, 0.72, 1.0);
uniform vec4 shade_tone : source_color = vec4(0.40, 0.41, 0.44, 1.0);
uniform vec4 hot_tone : source_color = vec4(1.0, 0.8, 0.5, 1.0);
uniform float hot = 0.0;            // 0 = plain dust, 1 = the whole middle glows
uniform float power = 1.0;          // how bright the hot part is
uniform float churn = 0.35;         // how fast it rolls
uniform float soft = 0.42;          // how wide the edge thins out: 0.16 = nearly cut out with scissors
instance uniform float seed = 0.0;

varying float over_floor;
varying float ball_size;
varying float ahead;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 middle = MODEL_MATRIX[3].xyz;
	vec3 here = middle + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	ball_size = max(size, 0.01);
	ahead = -(VIEW_MATRIX * vec4(middle, 1.0)).z;
	over_floor = here.y / max(size * 0.22, 0.01);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(here, 1.0);
}

// Whole-number maths on purpose: with sin() the graphics card rounds the same corner differently in two places, and the
// clouds fall apart into squares.
float hash(vec2 p) {
	uvec2 n = uvec2(ivec2(round(p)));
	uint h = (n.x * 1597334677u) ^ (n.y * 3812015801u);
	h = (h ^ (h >> 15u)) * 2246822519u;
	h = (h ^ (h >> 13u)) * 3266489917u;
	h ^= h >> 16u;
	return float(h >> 8u) / 16777215.0;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	return noise(p) * 0.52 + noise(p * 2.1 + 5.0) * 0.27 + noise(p * 4.3 + 9.0) * 0.14 + noise(p * 8.7) * 0.07;
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	at.y = -at.y;
	float r = length(at);
	vec2 own = vec2(seed * 37.0, seed * 91.0);
	vec2 roll = own + vec2(0.0, -TIME * churn);
	float bumps = fbm(at * 2.6 + roll);
	float body = 1.0 - r + (bumps - 0.5) * 0.9 - 0.22;
	float lit = at.y * 0.55 - at.x * 0.35 + (fbm(at * 3.4 + roll + 3.0) - 0.5) * 2.4;
	// three layers with soft borders: shade, middle, light
	vec4 tone = mix(shade_tone, light_tone, 0.45 * smoothstep(-0.55, -0.1, lit) + 0.55 * smoothstep(0.0, 0.6, lit));
	float core = smoothstep(0.75 - hot * 0.7, 0.95 - hot * 0.7, body + (bumps - 0.5) * 0.7) * step(0.001, hot);
	tone.rgb = mix(tone.rgb, hot_tone.rgb * power, core);
	ALBEDO = tone.rgb;
	// a ball that the camera flies into melts away instead of popping
	float near = smoothstep(0.25, 0.9, ahead / ball_size);
	ALPHA = clamp(smoothstep(0.0, soft, body) * tone.a * smoothstep(-0.1, 1.0, over_floor) * near, 0.0, 1.0);
}
