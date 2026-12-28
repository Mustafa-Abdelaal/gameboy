shader_type spatial;
// Large angular rocks thrown up close to the camera, drawn as in the anime: a cut shape in two browns, light on top, dark
// below, each turning as it flies. An upright sheet that turns to the camera and holds up to ten rocks.
render_mode cull_disabled, depth_draw_never, shadows_disabled, blend_mix, diffuse_lambert_wrap, specular_disabled;
#include "res://assets/props/madara_susanoo/susanoo_common.gdshaderinc"

instance uniform float age = -1.0;
instance uniform float own = 0.0;
instance uniform float late = 0.0;  // seconds it starts after the first
instance uniform vec2 heap = vec2(5.0, 9.0);  // half the width they start over, metres a second the fastest goes up
uniform vec2 size = vec2(16.0, 12.0);
uniform float rocks = 8.0;
uniform float smallest = 0.16;  // metres from the middle to a corner
uniform float largest = 0.85;
uniform float falls = 13.0;
uniform vec3 light_color : source_color = vec3(0.56, 0.45, 0.28);
uniform vec3 mid_color : source_color = vec3(0.43, 0.33, 0.20);
uniform vec3 dark_color : source_color = vec3(0.29, 0.22, 0.14);
uniform float own_light = 0.22;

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
	float soft = max(fwidth(p.x), 0.002);
	float cover = 0.0;
	vec3 color = dark_color;
	for (int i = 0; i < int(rocks); i++) {
		float a = hash3(vec3(float(i) + 1.0, own, 2.0));
		float b = hash3(vec3(float(i) + 1.0, own, 5.0));
		float c = hash3(vec3(float(i) + 1.0, own, 8.0));
		float r = mix(smallest, largest, a * a);
		float from = (b * 2.0 - 1.0) * heap.x;
		// most of the way is behind them at once: they burst out, then hang and fall
		float burst = 1.0 - exp(-t * 9.0);
		vec2 middle = vec2(from * (0.55 + 0.45 * burst) + (b - 0.5) * 5.0 * t,
				-r + burst * heap.y * 0.55 * mix(0.35, 1.0, c) + heap.y * 0.35 * c * t - 0.5 * falls * t * t);
		vec2 off = (p - middle) / r;
		if (dot(off, off) > 1.6) {
			continue;
		}
		float spin = c * 6.28 + (b - 0.5) * 9.0 * t;
		vec2 q = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * off;
		q.x *= mix(1.0, 1.7, b);
		float out_by = -10.0;
		for (int k = 0; k < 6; k++) {
			float way = (float(k) + 0.75 * hash3(vec3(float(k), float(i), own))) * 1.0472;
			out_by = max(out_by, dot(q, vec2(cos(way), sin(way))) - mix(0.62, 0.95, hash3(vec3(float(i), own, float(k) + 3.0))));
		}
		float inside = smoothstep(soft, -soft, out_by * r);
		if (inside > 0.0) {
			// three flat faces that meet in one corner inside the rock
			vec2 corner = vec2(a - 0.5, c - 0.5) * 0.45;
			float ridge = off.y - corner.y - abs(off.x - corner.x) * 0.35;
			vec3 face = mix(off.x > corner.x + off.y * 0.3 ? dark_color : mid_color, light_color, smoothstep(-0.03, 0.03, ridge));
			color = mix(color, face, inside);
			cover = max(cover, inside);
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
