shader_type spatial;
render_mode unshaded, fog_disabled, blend_mix, cull_back, depth_draw_never, shadows_disabled;
// The torn air round a falling meteor, drawn on a ball a little larger than the rock: thin white lines that leave the
// lowest point (the mesh's -Y) and curl over like petals, short streaks above them and a shell of air on the lower rim.
// The lines ripple and run upward.

uniform vec3 air_colour : source_color = vec3(0.93, 0.95, 0.98);
uniform float petals = 7.0;
uniform float height = 1.12;      // how far up the petals reach, in radians from the lowest point
uniform float line = 0.022;       // half the width of a line, in radians
uniform float speed = 0.5;
uniform float strength = 1.0;
uniform bool petals_on = true;

varying vec3 at;

void vertex() {
	at = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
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
	return 1.0 - smoothstep(w * 0.55, w, abs(d));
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
		a = max(a, stroke(side, wide) * step(theta, tall * 0.68));
		// an inner tongue in every other petal
		float inner = tall * (0.36 + 0.16 * sqrt(max(1.0 - u * u * 3.0, 0.0)));
		a = max(a, stroke(theta - inner, wide * 0.8) * step(abs(u), 0.55) * step(0.45, hash(vec2(cell, 8.0))));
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
	a = max(a, smoothstep(0.45, 0.85, rim + 0.25 * (wisp - 0.5)) * lower * (0.25 + 0.75 * wisp));
	a = max(a, smoothstep(0.72, 0.95, rim) * (1.0 - smoothstep(1.3, 2.2, theta)) * smoothstep(0.5, 0.75, noise(vec3(phi * 9.0, theta * 5.0 - run * 5.0, 4.0))));
	// a soft bright cap where it meets the air first
	a = max(a, (1.0 - smoothstep(0.03, 0.2, theta + ragged * 0.12)) * 0.8);

	ALBEDO = air_colour;
	ALPHA = clamp(a * strength, 0.0, 1.0);
}
