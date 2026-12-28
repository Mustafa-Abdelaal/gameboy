shader_type spatial;
render_mode unshaded, fog_disabled, blend_mix, cull_back, depth_draw_never, shadows_disabled;
// The torn air round a falling meteor, drawn on a ball a little larger than the rock: soft white lines that lie
// over the underside like scales, row over row from the lowest point (the mesh's -Y), short streaks above them and a shell of air on the lower rim.
// The lines ripple and run upward.

uniform vec3 air_colour : source_color = vec3(0.93, 0.95, 0.98);
uniform float petals = 9.0;
uniform float height = 1.35;      // how far up the petals reach, in radians from the lowest point
uniform float line = 0.024;       // half the width of a line, in radians
uniform float speed = 0.5;
uniform float strength = 1.0;
uniform bool petals_on = true;

varying vec3 at;

void vertex() {
	at = VERTEX;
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

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec2 o = i.xy + i.z * 37.0;
	float a = mix(mix(hash(o), hash(o + vec2(1.0, 0.0)), f.x), mix(hash(o + vec2(0.0, 1.0)), hash(o + vec2(1.0, 1.0)), f.x), f.y);
	o += 37.0;
	float b = mix(mix(hash(o), hash(o + vec2(1.0, 0.0)), f.x), mix(hash(o + vec2(0.0, 1.0)), hash(o + vec2(1.0, 1.0)), f.x), f.y);
	return mix(a, b, f.z);
}

// a line of half width `w` at distance `d`, with a soft edge
float stroke(float d, float w) {
	float k = clamp(1.0 - abs(d) / w, 0.0, 1.0);
	return k * k * (3.0 - 2.0 * k);
}

void fragment() {
	vec3 d = normalize(at);
	float theta = acos(clamp(-d.y, -1.0, 1.0));
	float phi = atan(d.z, d.x);
	float run = TIME * speed;
	vec3 flow = vec3(d.x, d.y - run, d.z);
	float ragged = noise(flow * 9.0) - 0.5 + 0.5 * (noise(flow * 23.0) - 0.5);
	float a = 0.0;

	if (petals_on) {
		float s = phi / TAU * petals + 0.09 * sin(theta * 5.0 - run * 6.0) + ragged * 0.07;
		float cell = mod(floor(s), petals);
		float u = fract(s) * 2.0 - 1.0;                  // -1 and 1 are the sides of a petal
		float tall = height * (0.72 + 0.42 * hash(vec2(cell, 3.0)));
		float top = tall * (0.66 + 0.34 * sqrt(max(1.0 - u * u * u * u, 0.0))) + ragged * 0.07;
		float wide = line * (0.6 + 1.1 * noise(flow * 5.0)) * smoothstep(0.02, 0.45, theta);
		// the round top of the petal
		a = max(a, stroke(theta - top, wide * 1.35));
		// its two sides, down to the lowest point
		float side = (1.0 - abs(u)) * PI / petals * max(sin(theta), 0.02);
		a = max(a, stroke(side, wide) * (1.0 - smoothstep(height * 0.3, height * 0.6, theta)));
		// rows of scales above and below, each half a petal further round
		for (int row = 0; row < 4; row++) {
			float turned = s + 0.5 * float(row % 2) + float(row) * 3.0;
			float one = mod(floor(turned), petals);
			float v = fract(turned) * 2.0 - 1.0;
			float base = height * (0.34 + 0.3 * float(row)) * (0.86 + 0.28 * hash(vec2(one, 11.0 + float(row))));
			float arch = base + 0.26 * sqrt(max(1.0 - v * v, 0.0)) + ragged * 0.12;
			float torn_line = smoothstep(0.25, 0.6, noise(flow * 6.0 + float(row) * 7.0));
			a = max(a, stroke(theta - arch, wide * 1.2) * torn_line * (0.95 - 0.16 * float(row)));
		}
		// short streaks that fly up past the petals
		float lane = phi / TAU * 46.0 + ragged * 0.25;
		float which = mod(floor(lane), 46.0);
		float along = fract(theta * 0.9 - run * (0.8 + hash(vec2(which, 1.0))) + hash(vec2(which, 2.0)));
		float dash = smoothstep(0.0, 0.3, along) * (1.0 - smoothstep(0.3, 0.42, along));
		float thin = (0.5 - abs(fract(lane) - 0.5)) / 46.0 * TAU * sin(theta);
		a = max(a, (1.0 - smoothstep(0.0, 0.012 * dash + 0.0001, abs(thin - 0.06 * TAU / 46.0))) * dash
				* step(0.62, hash(vec2(which, 5.0))) * smoothstep(height * 0.75, height * 1.05, theta) * (1.0 - smoothstep(1.7, 2.3, theta)) * 0.85);
	}

	// the shell of air that hugs the lower rim
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = 1.0 - facing;
	float lower = 1.0 - smoothstep(0.85, 1.75, theta);
	float wisp = noise(vec3(phi * 5.0, theta * 2.2 - run * 3.0, 1.0));
	a = max(a, smoothstep(0.45, 0.85, rim + 0.25 * (wisp - 0.5)) * lower * 0.6 * wisp * wisp);
	// a soft bright cap where it meets the air first
	a = max(a, (1.0 - smoothstep(0.03, 0.2, theta + ragged * 0.12)) * 0.8);

	// no hard outline: right at the edge of the ball the air is gone, or it looks like a glass bubble
	a *= smoothstep(0.2, 0.55, facing);

	ALBEDO = air_colour;
	ALPHA = clamp(a * strength, 0.0, 1.0);
}
