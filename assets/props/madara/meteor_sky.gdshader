shader_type spatial;
render_mode unshaded, fog_disabled, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// The sky of Madara's ultimate, on a huge ball round the arena: a dim grey-blue deck of cloud that the meteor has pushed
// open in a ring. The ring is centred on where the meteor is seen from the camera, so it parts round it from any view.
// It fades out above the horizon, where the arena's own backdrop stays.

uniform vec3 meteor_at = vec3(0.0, 60.0, -40.0);
uniform float meteor_size = 30.0;
uniform float open = 1.0;           // how wide the ring is pushed
uniform float fade = 1.0;
uniform float closed = 1.0;         // how much of the sky the cloud covers
uniform float gloom = 0.0;          // 1 = the light is taken away by what comes down
uniform float burn = 0.0;           // 1 = the whole sky is lit by the fire on the ground: dark orange, bright over it
uniform vec3 fire_at = vec3(0.0, 0.0, -44.0);
uniform vec3 high_blue : source_color = vec3(0.22, 0.29, 0.40);
uniform vec3 low_blue : source_color = vec3(0.44, 0.50, 0.59);
uniform vec3 cloud_light : source_color = vec3(0.60, 0.64, 0.71);
uniform vec3 cloud_shade : source_color = vec3(0.27, 0.31, 0.41);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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
	float total = 0.0;
	float size = 0.5;
	for (int i = 0; i < 6; i++) {
		total += noise(p) * size;
		p = mat2(vec2(1.62, 1.18), vec2(-1.18, 1.62)) * p;
		size *= 0.52;
	}
	return total;
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 d = normalize(world - eye);
	vec3 m = normalize(meteor_at - eye);
	float far = length(meteor_at - eye);
	float disc = asin(clamp(meteor_size / far, 0.0, 0.95));     // how large the meteor looks
	float away = acos(clamp(dot(d, m), -1.0, 1.0));
	float up = max(d.y, 0.0);

	vec3 colour = mix(low_blue, high_blue, smoothstep(0.02, 0.75, up));

	// flat layers of cloud high above
	vec2 flat_at = d.xz / (up + 0.14);
	vec2 drift = vec2(TIME * 0.012, TIME * 0.005);
	vec2 warp = vec2(fbm(flat_at * 1.3 + 7.0), fbm(flat_at * 1.3 + 19.0));
	float body = fbm(flat_at * vec2(0.9, 1.7) + warp * 1.6 + drift);
	float cover = smoothstep(mix(0.43, 0.12, closed), mix(0.72, 0.46, closed), body);
	float lit = smoothstep(0.45, 0.8, fbm(flat_at * vec2(0.9, 1.7) + warp * 1.6 + drift + vec2(0.0, 0.14)));
	vec3 cloud = mix(cloud_light, cloud_shade, lit * 0.8 + smoothstep(0.66, 0.85, body) * 0.3);

	// the ring: clear blue round the meteor, then a bank of cloud piled up by it
	float ring_at = disc * (1.12 + 0.28 * open);
	vec3 side = normalize(cross(m, vec3(0.0, 1.0, 0.0)));
	vec3 top = cross(side, m);
	float round_at = atan(dot(d, top), dot(d, side));
	vec2 circle = vec2(cos(round_at), sin(round_at));
	float torn = (fbm(circle * 4.0 + away * 3.0 + drift * 6.0) - 0.5) * 0.3 + (fbm(circle * 13.0 + away * 9.0) - 0.5) * 0.13;
	float x = away + torn - ring_at;
	float clear = 1.0 - smoothstep(-0.06, 0.02, x);
	float bank = smoothstep(-0.02, 0.015, x) * (1.0 - smoothstep(0.1, 0.34, x));
	float puff = fbm(circle * 7.0 + vec2(away * 14.0, -away * 9.0));
	vec3 bank_colour = mix(cloud_light * 1.05, cloud_shade, smoothstep(0.04, 0.26, x + (puff - 0.5) * 0.22));
	cover *= 1.0 - clear * 0.6;
	colour = mix(colour, cloud, cover);
	colour = mix(colour, bank_colour, bank * smoothstep(0.2, 0.45, puff + 0.12) * min(open + 0.4, 1.0));
	// thin lines of air driven outward through the ring
	float spoke = noise(circle * 38.0) * noise(circle * 17.0 + 3.0);
	colour = mix(colour, cloud_light, smoothstep(0.45, 0.7, spoke) * smoothstep(0.0, 0.08, x) * (1.0 - smoothstep(0.1, 0.5, x)) * 0.55);

	// far away over the ground everything ends in one flat haze
	colour = mix(mix(low_blue, cloud_light, 0.4), colour, smoothstep(0.01, 0.13, d.y));

	// the light of the explosion under the clouds: brown-red high up, orange near the fire
	float grey = dot(colour, vec3(0.3, 0.59, 0.11));
	float off = acos(clamp(dot(d, normalize(fire_at - eye)), -1.0, 1.0));
	vec3 lit_by_fire = mix(vec3(0.07, 0.018, 0.008), vec3(0.50, 0.15, 0.035), smoothstep(0.10, 0.42, grey));
	lit_by_fire += vec3(1.0, 0.40, 0.09) * exp(-off * off * 2.2) * (0.35 + 1.1 * grey);
	colour = mix(colour, lit_by_fire, burn);

	ALBEDO = colour * mix(1.0, 0.45, gloom);
	ALPHA = smoothstep(-0.45, -0.35, d.y) * fade;
}
