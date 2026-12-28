shader_type spatial;
// One heap of the wall of dust a great blow throws up, drawn as in the anime: tall pointed and rounded peaks with a hard
// edge in two flat tones, cream and tan. An upright sheet that turns to the camera. It shoots up, stands and is torn apart.
render_mode cull_disabled, depth_draw_never, shadows_disabled, blend_mix, diffuse_lambert_wrap, specular_disabled;
#include "res://assets/props/madara_susanoo/susanoo_common.gdshaderinc"

instance uniform float age = -1.0;
instance uniform float own = 0.0;
instance uniform float late = 0.0;  // seconds it starts after the first
instance uniform vec2 heap = vec2(5.0, 5.0);  // half width, height, metres
uniform vec2 size = vec2(16.0, 13.0);
uniform float shoot = 7.0;
uniform float torn_from = 0.95;
uniform float torn_to = 1.48;
uniform float sink = 0.0;  // the share of its height it loses while it is torn apart
uniform float peaks = 0.42;  // points in a metre
uniform float lump = 2.6;  // metres from one shadow to the next
uniform vec3 light_color : source_color = vec3(0.90, 0.85, 0.68);
uniform vec3 dark_color : source_color = vec3(0.70, 0.60, 0.46);
uniform vec3 scrap_color : source_color = vec3(0.30, 0.25, 0.22);
uniform float own_light = 0.35;  // so that it still reads in a dark arena

void vertex() {
	vec3 to_eye = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec3 ahead = normalize(vec3(to_eye.x, 0.0, to_eye.z));
	vec3 side = cross(vec3(0.0, 1.0, 0.0), ahead);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(ahead, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

// A row of leaning points of uneven height, 0 to 1.
float points(float x, float number) {
	float cell = floor(x);
	float saw = 1.0 - abs(fract(x) * 2.0 - 1.0);
	return mix(saw, sin(saw * 1.5708), step(0.6, hash3(vec3(cell, own, number)))) * (0.35 + 0.65 * hash3(vec3(cell, number, own + 3.0)));
}

// How high the crest is over this place, 0 to 1: big points with small ones on them, on one steep heap.
float crest(vec2 p, float wide) {
	float lean = (noise3(vec3(p.x * 0.35, p.y * 0.35, own * 7.0)) - 0.5) * 2.2;
	float line = (p.x + lean) * peaks + own * 1.7;
	float heap_shape = 1.0 - pow(clamp(abs(p.x) / wide, 0.0, 1.0), 1.5);
	return heap_shape * (0.52 + 0.40 * points(line, 1.0) + 0.12 * points(line * 3.1, 2.0));
}

// The tan shadow under each lump: a round spot with another round spot cut out of its lower side.
float shadow(vec2 p) {
	float found = 0.0;
	p += (vec2(noise3(vec3(p * 0.9, own)), noise3(vec3(p * 0.9, own + 9.0))) - 0.5) * 1.5;
	vec2 cell = floor(p / lump);
	for (int i = 0; i < 9; i++) {
		vec2 c = cell + vec2(float(i % 3) - 1.0, float(i / 3) - 1.0);
		float h = hash3(vec3(c, own * 3.0));
		vec2 middle = (c + 0.5 + (vec2(h, hash3(vec3(c, own + 5.0))) - 0.5) * 0.7) * lump;
		float r = lump * mix(0.22, 0.52, hash3(vec3(c.yx, own)));
		float inside = step(length(p - middle), r) * step(r, length(p - middle - vec2((h - 0.5) * 0.9, -0.42) * r));
		found = max(found, inside * step(0.35, h));
	}
	return found;
}

void fragment() {
	float t = age - late;
	if (t < 0.0) {
		discard;
	}
	vec2 p = vec2((UV.x - 0.5) * size.x, (1.0 - UV.y) * size.y);
	float grown = (1.0 - exp(-t * shoot)) * (1.0 + 0.14 * t);
	float wide = heap.x * (0.7 + 0.3 * grown);
	float tall = max(heap.y * grown * (1.0 - sink * smoothstep(torn_from, torn_to, age)), 0.01);
	float over = crest(p, wide) - p.y / tall;
	float n = noise3(vec3(p * vec2(0.8, 0.5) - vec2(0.0, t * 1.2), own * 13.0)) * 0.65 + noise3(vec3(p * 2.1, own * 3.0)) * 0.35;
	float torn = smoothstep(torn_from, torn_to, age) * 1.15 - 0.1;
	float cover = smoothstep(0.0, max(fwidth(over), 0.004) * 1.5, over) * smoothstep(0.0, 0.05, n - torn);
	if (cover <= 0.004) {
		discard;
	}
	vec3 color = mix(light_color, dark_color, shadow(p - vec2(0.0, tall * 0.5)));
	// small dark scraps thrown up inside it
	vec2 cell = p * 2.2 + vec2(0.0, -t * 5.0);
	vec2 at = fract(cell) - 0.5;
	float turned = hash3(vec3(floor(cell), own + 1.0)) * 6.28;
	at = mat2(vec2(cos(turned), sin(turned)), vec2(-sin(turned), cos(turned))) * at;
	float scrap = step(0.90, hash3(vec3(floor(cell), own))) * step(abs(at.x) * 0.8 + abs(at.y) * 2.0, 0.26);
	color = mix(color, scrap_color, scrap);
	NORMAL = normalize(vec3(0.0, 0.75, 0.65));
	ALBEDO = color;
	EMISSION = color * own_light;
	ALPHA = cover;
}
