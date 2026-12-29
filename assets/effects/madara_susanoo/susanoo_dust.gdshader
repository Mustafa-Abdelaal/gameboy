shader_type spatial;
// One cloud of the dust a great blow throws up: round billows piled on each other, dark and thick at the foot, light and thin at the
// top, with soft edges one can see through. An upright sheet that turns to the camera. It shoots up, rolls on, and thins out from its edges.
render_mode cull_disabled, depth_draw_never, shadows_disabled, blend_mix, diffuse_lambert_wrap, specular_disabled;
#include "res://assets/props/madara_susanoo/susanoo_common.gdshaderinc"

instance uniform float age = -1.0;
instance uniform float own = 0.0;
instance uniform float late = 0.0;  // seconds it starts after the first
instance uniform vec2 heap = vec2(5.0, 5.0);  // half width, height, metres
instance uniform float pace = 1.0;  // how much faster this one lives than the others
instance uniform float slant = 0.0;  // metres its top leans to the side for each metre up
uniform vec2 size = vec2(16.0, 13.0);
uniform float shoot = 7.0;
uniform float torn_from = 0.95;
uniform float torn_to = 1.48;
uniform float sink = 0.0;  // the share of its height it loses while it thins out
uniform float peaks = 0.42;  // points in a metre; 0 = one round heap
uniform float lump = 1.6;  // metres from one billow to the next
uniform float climb = 1.2;  // metres a second the billows roll upward
uniform float edge = 1.3;  // metres over which its edge goes from nothing to full
uniform float bend = 1.1;  // how far the billows are pulled out of round, in lumps
uniform float thick = 0.94;  // how much of what stands behind it the full dust hides
uniform vec3 light_color : source_color = vec3(0.86, 0.78, 0.63);
uniform vec3 mid_color : source_color = vec3(0.62, 0.52, 0.40);
uniform vec3 dark_color : source_color = vec3(0.30, 0.24, 0.20);
uniform float own_light = 0.22;  // so that it still reads in a dark arena

void vertex() {
	vec3 to_eye = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec3 ahead = normalize(vec3(to_eye.x, 0.0, to_eye.z));
	vec3 side = cross(vec3(0.0, 1.0, 0.0), ahead);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(ahead, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

// Round billows, 1 in the middle of one and 0 in the creases between them.
float balls(vec2 p, float number) {
	vec2 cell = floor(p);
	float near = 1.0;
	for (int i = 0; i < 9; i++) {
		vec2 c = cell + vec2(float(i % 3) - 1.0, float(i / 3) - 1.0);
		vec2 at = c + 0.5 + (vec2(hash3(vec3(c, own + number)), hash3(vec3(c.yx, own + number + 4.0))) - 0.5) * 0.8;
		vec2 off = p - at;
		near = min(near, dot(off, off));
	}
	return 1.0 - near;
}

float billows(vec2 p) {
	return balls(p / lump, 1.0) * 0.62 + balls(p / lump * 2.3 + 3.7, 2.0) * 0.27 + balls(p / lump * 5.1 + 9.1, 3.0) * 0.11;
}

// How high the cloud stands here, 0 to 1: an uneven heap, with leaning points where `peaks` asks for them.
float crest(float x, float wide) {
	float across = clamp(abs(x) / wide, 0.0, 1.0);
	float heap_shape = 1.0 - pow(across, 1.7);
	float line = x * peaks + own * 1.7;
	float point = 1.0 - abs(fract(line) * 2.0 - 1.0);
	point = smoothstep(0.0, 1.0, point) * (0.4 + 0.6 * hash3(vec3(floor(line), own, 1.0)));
	float slow = noise3(vec3(x * 0.55, own * 7.0, 0.5));
	return heap_shape * (0.42 + 0.33 * slow + 0.36 * point);
}

void fragment() {
	float t = (age - late) * pace;
	if (t < 0.0) {
		discard;
	}
	vec2 p = vec2((UV.x - 0.5) * size.x, (1.0 - UV.y) * size.y);
	p.x -= slant * p.y;
	float grown = (1.0 - exp(-t * shoot)) * (1.0 + 0.10 * t);
	float gone = smoothstep(torn_from, torn_to, t);
	float wide = heap.x * (0.62 + 0.38 * grown);
	float tall = max(heap.y * grown * (1.0 - sink * gone), 0.01);
	if (abs(p.x) > wide + lump || p.y > tall * 1.15 + lump) {
		discard;
	}
	vec2 warp = vec2(noise3(vec3(p * 0.7, own + t * 0.8)), noise3(vec3(p * 0.7 + 9.0, own - t * 0.8))) - 0.5;
	vec2 rolled = p + warp * lump * bend - vec2(0.0, t * climb);
	float here = billows(rolled);
	// thickness in metres: how far inside the heap, pushed out by the billows
	float inside = (crest(p.x + warp.x * 1.6, wide) * tall - p.y) + (here - 0.62) * lump * 1.7;
	inside = min(inside, (wide - abs(p.x)) * 0.9 + (here - 0.62) * lump);
	inside -= gone * (edge * 1.2 + (1.0 - here) * lump * 3.0);
	float cover = smoothstep(0.0, edge * mix(0.45, 1.0, noise3(vec3(p * 0.45, own + 20.0))), inside);
	// thinner high up and while it goes, and never a hard line where it stands on the ground
	float up = clamp(p.y / max(tall, 0.5), 0.0, 1.0);
	cover *= mix(1.0, 0.72, up) * (1.0 - gone * gone) * smoothstep(-0.05, 0.5, p.y - 0.25);
	// the picture ends before the sheet does
	cover *= smoothstep(0.5, 0.44, abs(UV.x - 0.5)) * smoothstep(0.0, 0.08, UV.y);
	cover *= thick;
	if (cover <= 0.004) {
		discard;
	}
	// light from above and one side: the billow is lit where it rises toward it
	float lit = here - billows(rolled + vec2(0.35, 0.60) * lump * 0.42);
	float tone = 0.40 + lit * 1.5 + (here - 0.6) * 0.5 + (up - 0.35) * 0.55;
	vec3 color = mix(dark_color, mid_color, smoothstep(0.10, 0.34, tone));
	color = mix(color, light_color, smoothstep(0.46, 0.66, tone));
	color = mix(dark_color, color, mix(0.45, 1.0, smoothstep(0.0, 0.45, up)));
	NORMAL = normalize(vec3((lit - 0.1) * 0.6, 0.75, 0.65));
	ALBEDO = color;
	EMISSION = color * own_light;
	ALPHA = cover;
}
