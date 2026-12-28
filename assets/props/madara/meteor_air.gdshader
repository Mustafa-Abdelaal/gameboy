shader_type spatial;
render_mode unshaded, fog_disabled, blend_mix, cull_back, depth_draw_never, shadows_disabled;
// The torn air round a falling meteor, drawn on a ball a little larger than the rock: it lies
// over the underside like the scales of a fish, row over row from the lowest point (the mesh's -Y), each with a pale torn upper edge and dark
// rock under it, and a shell of air on the lower rim. The rows run upward.

uniform vec3 air_colour : source_color = vec3(0.93, 0.95, 0.98);
uniform vec3 gap_colour : source_color = vec3(0.09, 0.10, 0.12);
uniform float scales = 22.0;      // how many stand side by side in one row round the rock
uniform float height = 1.35;      // how far up they are full, in radians from the lowest point
uniform float speed = 0.5;
uniform float strength = 1.0;
uniform bool scales_on = true;

varying vec3 at;

void vertex() {
	at = VERTEX;
	// The rock is bumpy and pokes out of the ball. Only the depth is pulled a little towards the camera, so the air lies over
	// the bumps instead of being cut by them; its place in the picture stays the same.
	vec3 seen = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 middle = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec4 here = PROJECTION_MATRIX * vec4(seen, 1.0);
	float pull = min(0.3 * length(seen - middle), 0.5 * length(seen));
	vec4 nearer = PROJECTION_MATRIX * vec4(seen - normalize(seen) * pull, 1.0);
	here.z = nearer.z / max(nearer.w, 0.001) * here.w;
	POSITION = here;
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

void fragment() {
	vec3 d = normalize(at);
	float theta = acos(clamp(-d.y, -1.0, 1.0));
	float phi = atan(d.z, d.x);
	float run = TIME * speed;
	vec3 flow = vec3(d.x, d.y - run, d.z);
	float ragged = noise(flow * 9.0) - 0.5 + 0.5 * (noise(flow * 23.0) - 0.5);
	float a = 0.0;

	float dark = 0.0;

	if (scales_on) {
		// Rows from the lowest point upward. With the logarithm a scale is as high as it is wide everywhere: small where the air
		// meets the rock, larger up the sides.
		float n = floor(scales * 0.5) * 2.0;
		float row_at = log(tan(clamp(theta, 0.02, 3.0) * 0.5)) * n / TAU * 1.25 + 40.0 - run + ragged * 0.5;
		float around = phi / TAU * n + ragged * 0.16;
		// the scale nearest to the lowest point lies on top of those behind it
		for (int back = 0; back <= 3; back++) {
			float row = floor(row_at) - float(back);
			float s = around + 0.5 * mod(row, 2.0);
			float cell = mod(floor(s), n);
			float u = fract(s) * 2.0 - 1.0;
			float own = hash(vec2(cell, row));
			float top = 1.0 + 1.5 * sqrt(max(1.0 - u * u * 0.96, 0.0)) + (own - 0.5) * 0.5;
			float inside = top - (row_at - row);             // 0 = on the scale's upper edge
			float over = smoothstep(-0.03, 0.05, inside);
			// fine hairs of air that hang from the edge into the scale
			float hair = noise(vec3(u * 7.0 + cell * 19.0, row * 7.0, inside * 0.7)) * 0.6 + noise(vec3(u * 17.0 + cell * 31.0, row * 11.0, inside * 1.3)) * 0.4;
			float band = 1.0 - smoothstep(0.0, 0.10 + 0.8 * hair * hair, inside);
			band *= 0.55 + 0.45 * own;
			a = mix(a, band, over);
			dark = mix(dark, smoothstep(0.25, 1.1, inside), over);
		}
		float torn = 0.62 + 0.6 * noise(flow * 3.5);
		float reach = 1.0 - 0.8 * smoothstep(height, height + 0.7, theta);
		a *= torn * reach;
		dark *= reach;
	}

	// the shell of air that hugs the lower rim
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = 1.0 - facing;
	float lower = 1.0 - smoothstep(0.85, 1.75, theta);
	float wisp = noise(vec3(phi * 5.0, theta * 2.2 - run * 3.0, 1.0));
	a = max(a, smoothstep(0.45, 0.85, rim + 0.25 * (wisp - 0.5)) * lower * 0.35 * wisp * wisp);
	// a soft bright cap where it meets the air first
	a = max(a, (1.0 - smoothstep(0.03, 0.2, theta + ragged * 0.12)) * 0.8);

	// no hard outline: right at the edge of the ball the air is gone, or it looks like a glass bubble
	a *= smoothstep(0.2, 0.55, facing);

	a = clamp(a * strength, 0.0, 1.0);
	float under = clamp(dark * 0.75 * strength, 0.0, 1.0) * smoothstep(0.2, 0.55, facing) * (1.0 - a);
	ALBEDO = mix(gap_colour, air_colour, a / max(a + under, 0.001));
	ALPHA = a + under;
}
