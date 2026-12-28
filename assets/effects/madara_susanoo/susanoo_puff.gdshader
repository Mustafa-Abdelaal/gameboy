shader_type spatial;
// Dust close to the camera, drawn as in the anime: big round puffs piled on each other, cream, each with a tan crescent on
// its under side, hard edges. An upright sheet that turns to the camera. It bursts up, stands, and breaks into balls that shrink.
render_mode cull_disabled, depth_draw_never, shadows_disabled, blend_mix, diffuse_lambert_wrap, specular_disabled;
#include "res://assets/props/madara_susanoo/susanoo_common.gdshaderinc"

instance uniform float age = -1.0;
instance uniform float own = 0.0;
instance uniform float late = 0.0;  // seconds it starts after the first
instance uniform vec2 heap = vec2(5.0, 5.0);  // half width, height, metres
uniform vec2 size = vec2(16.0, 13.0);
uniform float shoot = 16.0;
uniform float torn_from = 0.22;
uniform float torn_to = 0.55;
uniform float lump = 1.5;  // metres from one puff to the next
uniform float climb = 1.6;  // metres a second the puffs roll upward
uniform vec3 light_color : source_color = vec3(0.93, 0.88, 0.72);
uniform vec3 mid_color : source_color = vec3(0.84, 0.76, 0.60);
uniform vec3 dark_color : source_color = vec3(0.68, 0.57, 0.42);
uniform float own_light = 0.35;  // so that it still reads in a dark arena

void vertex() {
	vec3 to_eye = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec3 ahead = normalize(vec3(to_eye.x, 0.0, to_eye.z));
	vec3 side = cross(vec3(0.0, 1.0, 0.0), ahead);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(ahead, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	float t = age - late;
	if (t < 0.0) {
		discard;
	}
	vec2 p = vec2((UV.x - 0.5) * size.x, (1.0 - UV.y) * size.y);
	float grown = 1.0 - exp(-t * shoot);
	vec2 wobble = vec2(noise3(vec3(p * 1.7, own + t * 2.0)), noise3(vec3(p * 1.7 + 9.0, own - t * 2.0))) - 0.5;
	vec2 moved = p + wobble * lump * 0.24;
	moved.y -= t * climb;
	vec2 cell = floor(moved / lump);
	float best = -100.0;
	vec3 color = light_color;
	float cover = 0.0;
	float soft = max(fwidth(p.x), 0.002) * 1.5;
	for (int i = 0; i < 25; i++) {
		vec2 c = cell + vec2(float(i % 5) - 2.0, float(i / 5) - 2.0);
		float h = hash3(vec3(c, own * 3.0 + 1.0));
		float k = hash3(vec3(c.yx, own + 5.0));
		vec2 middle = (c + 0.5 + (vec2(h, k) - 0.5) * 0.6) * lump;
		vec2 place = middle + vec2(0.0, t * climb);
		float across = place.x / (heap.x * (0.6 + 0.4 * grown));
		float top = heap.y * grown * (1.0 - across * across) * (0.75 + 0.5 * h);
		float r = lump * mix(0.75, 1.30, k) * smoothstep(-0.7, 0.5, (top - place.y) / lump) * step(0.0, top);
		r *= 1.0 - smoothstep(0.0, 1.0, (t - torn_from - h * (torn_to - torn_from) * 0.45) / ((torn_to - torn_from) * 0.55));
		vec2 off = moved - middle;
		float in_it = r - length(off);
		float order = h * 1.4 - c.y * 0.55;
		if (r > 0.05 && in_it > -soft) {
			float edge = smoothstep(-soft, soft, in_it);
			cover = max(cover, edge);
			if (order > best && in_it > 0.0) {
				best = order;
				vec2 u = off / r;
				float crescent = length(u - vec2((k - 0.5) * 0.8, 0.42)) - 1.06;
				color = mix(light_color, mid_color, smoothstep(-0.02, 0.02, crescent + 0.16));
				color = mix(color, dark_color, smoothstep(-0.02, 0.02, crescent - 0.05) * step(0.35, k));
			}
		}
	}
	if (cover <= 0.004) {
		discard;
	}
	NORMAL = normalize(vec3(0.0, 0.75, 0.65));
	ALBEDO = color;
	EMISSION = color * own_light;
	ALPHA = cover;
}
