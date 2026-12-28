shader_type spatial;
// One slash cuts the black hole open. Black for three pictures, a hard white bar, two torn pieces of it, then the
// drawing: a thin magenta circle with deep violet inside, a white-pink line bent through it from lower left to upper
// right, and below the line a blade of magenta light with broken rock in it that ends at the circle.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

#include "welt_plate.gdshaderinc"

uniform vec4 magenta : source_color = vec4(0.93, 0.07, 0.85, 1.0);
uniform vec4 rose : source_color = vec4(1.0, 0.1, 0.35, 1.0);
uniform float black_for = 0.07; // when each of the drawings begins
uniform float bar_until = 0.14;
uniform float pieces_until = 0.2;
uniform float seconds = 0.92;

// A crisp four-pointed star.
float star(vec2 q, float size) {
	vec2 a = abs(q);
	return line(a.y, 0.0016) * max(1.0 - a.x / size, 0.0) + line(a.x, 0.0016) * max(1.0 - a.y / (size * 1.25), 0.0) + exp(-dot(q, q) / (size * size * 0.012));
}

void fragment() {
	float aspect = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	vec2 p = vec2((SCREEN_UV.x - 0.5) * aspect, SCREEN_UV.y - 0.5);
	float t = age - pieces_until; // 0 = the drawing appears
	float settle = 1.0 - exp(-max(t, 0.0) / 0.045);
	float beat = floor(age * 30.0);
	p += (vec2(hash1(beat), hash1(beat + 7.0)) - 0.5) * (0.03 * exp(-max(t, 0.0) / 0.06) + 0.003);
	p /= mix(1.16, 1.0, settle) + 0.05 * smoothstep(0.1, 0.72, t);
	vec3 col = vec3(0.0);

	// Along the line (u, 0 in the middle, 0.84 at the picture's edges) and across it (v, positive = lower right).
	vec2 dir = vec2(0.8066, -0.5911);
	vec2 rel = p - vec2(-0.0355, -0.005);
	float u = dot(rel, dir);
	float v = dot(rel, vec2(0.5911, 0.8066));
	v -= 0.08 * (1.0 - u * u / 0.7056); // the line is bent toward the lower right

	if (age < black_for) {
		col = vec3(0.0);
	} else if (age < bar_until) {
		float torn = (noise2(vec2(u * 40.0, 1.0)) - 0.5) * 0.008;
		col = vec3(3.0) * step(abs(v - 0.02 + 0.05 * u) + torn, 0.085);
	} else if (age < pieces_until) {
		float wide = 0.05 * smoothstep(-0.12, 0.05, u) + 0.02 * smoothstep(0.06, 0.3, u);
		float torn = (noise2(vec2(u * 22.0, 5.0)) - 0.5) * 0.03;
		float gap = smoothstep(0.012, 0.018, abs(u - 0.09 - v * 0.5));
		col = vec3(3.0) * step(abs(v - 0.03) + torn, wide) * gap * step(-0.12, u);
		col += vec3(2.0) * step(abs(v + 0.4 - u * 0.2), 0.002) * step(abs(u + 0.05), 0.07);
	} else {
		// Background: nearly black, slow dark shreds, red light where the line comes in, a breath of colour where it leaves.
		float shreds = fbm(p * vec2(5.0, 9.0) + vec2(-t * 0.8, t * 0.5));
		col += vec3(0.012, 0.008, 0.015) * smoothstep(0.5, 0.85, shreds);
		col += rose.rgb * 0.1 * exp(-abs(v) / 0.11) * smoothstep(0.1, -0.75, u);
		col += vec3(0.05, 0.028, 0.024) * exp(-abs(v) / 0.1) * smoothstep(0.5, 0.9, u);

		// The circle: thick and blurred when it appears, then a thin clean line with a few gaps that turn slowly.
		vec2 c = p - vec2(0.012, 0.0);
		float r = length(c);
		vec2 way = c / max(r, 0.001);
		float spin = 0.5 * t;
		way = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * way;
		float inside = smoothstep(0.452, 0.446, r);
		vec3 deep = mix(vec3(0.004, 0.0, 0.01), vec3(0.016, 0.0, 0.034), smoothstep(-0.3, 0.35, v));
		deep += magenta.rgb * 0.07 * exp(-abs(v - 0.04) / 0.08) * smoothstep(-0.05, 0.05, v);
		col = mix(col, deep, inside);
		float open = smoothstep(0.3, 0.34, noise2(way * 5.0 + 11.0)); // broken pieces
		open *= 1.0 - smoothstep(0.05, 0.02, abs(atan(c.x + 0.24, c.y - 0.4)) * 0.2); // and the place the blade broke
		float wide = mix(0.024, 0.0032, settle);
		float ring = smoothstep(wide, wide * mix(0.5, 0.7, settle), abs(r - 0.45));
		col += mix(magenta.rgb, vec3(1.0, 0.6, 1.0), 0.35 * settle) * ring * open * mix(0.8, 1.7, settle);
		col += magenta.rgb * exp(-abs(r - 0.45) / 0.012) * 0.22 * open;

		// The blade below the line. Its upper edge leaves the line toward the tip, its lower edge is torn at the start.
		float along = clamp((u + 0.34) / 0.84, 0.0, 1.0); // 0 at its torn start, 1 at the tip on the circle
		float ragged = (hash1(floor(u * 26.0)) - 0.4) * 0.03 + (noise2(vec2(u * 60.0, 3.0 + t * 0.6)) - 0.5) * 0.03;
		float low = 0.118 * pow(sin(pow(along, 0.8) * PI), 0.75) * settle * (1.0 + 0.12 * smoothstep(0.0, 0.7, t)) + ragged * smoothstep(0.75, 0.15, along) * smoothstep(0.0, 0.08, along);
		float up = 0.05 * smoothstep(0.55, 1.0, along);
		low = max(low, up * smoothstep(1.0, 0.985, along));
		float blade = smoothstep(low, low - 0.005, v) * smoothstep(up - 0.004, up + 0.002, v) * step(-0.34, u) * step(u, 0.5) * step(up, low);
		float down = clamp((v - up) / max(low - up, 0.004), 0.0, 1.0);
		vec3 light = mix(vec3(1.0, 0.72, 1.0) * 1.8, magenta.rgb * 1.6, smoothstep(0.15, 1.15, down + 0.4 * along));
		light *= 0.85 + 0.3 * noise2(vec2(u * 30.0, v * 9.0)) + 0.4 * exp(-pow((v - low) / 0.006, 2.0));
		// Broken rock in it: sharp dark spots, more of them at the torn start.
		vec2 g = vec2(u * 34.0 - t * 0.7, v * 46.0 + t * 0.4);
		float rock = smoothstep(0.6, 0.64, noise2(g) * 0.7 + noise2(g * 2.3 + 5.0) * 0.45 - 0.12 * along + 0.1 * (1.0 - abs(down - 0.6)));
		light = mix(light, vec3(0.1, 0.0, 0.11), rock * smoothstep(0.1, 0.3, down) * 0.92);
		col = mix(col, light, blade);
		col += magenta.rgb * 0.2 * exp(-max(v - low, 0.0) / 0.025) * step(low, v) * step(0.02, along) * step(along, 0.99);
		// A few pieces that broke off, under the start.
		vec2 k = vec2(u * 20.0 + t * 0.6, v * 22.0 - t * 0.9);
		float bits = step(0.79, noise2(k + 40.0)) * smoothstep(0.2, 0.1, v) * step(low, v) * smoothstep(-0.42, -0.3, u) * smoothstep(0.02, -0.12, u);
		col = mix(col, magenta.rgb * 1.2, bits);

		// The line itself: white-hot, red where it comes in, pointed at its lower end.
		float w = (0.0095 * smoothstep(-0.95, -0.35, u) + 0.001) * (1.0 + 0.12 * sin(age * 60.0)) + 0.012 * exp(-t / 0.05);
		col = mix(col, mix(rose.rgb * 1.6 + vec3(0.4, 0.3, 0.4), vec3(1.0, 0.86, 0.96), smoothstep(-0.8, -0.1, u)) * 2.6, smoothstep(w, w * 0.55, abs(v)));
		col += mix(rose.rgb, magenta.rgb, 0.35) * exp(-max(abs(v) - w, 0.0) / 0.014) * 0.95;
		col += rose.rgb * exp(-abs(v) / 0.05) * 0.3;

		// Two stars that jump along it, a new place every third picture.
		for (int i = 0; i < 2; i++) {
			float hop = floor(t * 9.0 + float(i) * 0.5) + float(i) * 13.0;
			float su = mix(-0.35, 0.45, hash1(hop + 2.0));
			vec2 at = vec2(u - su, v - 0.004);
			vec2 upright = vec2(dot(at, vec2(0.8066, 0.5911)), dot(at, vec2(-0.5911, 0.8066)));
			float blink = 1.0 - fract(t * 9.0 + float(i) * 0.5);
			col += vec3(1.0, 0.85, 1.0) * star(upright, 0.05 + 0.08 * hash1(hop + 5.0)) * 3.0 * blink;
		}
		// The last pictures: the light behind the cut swells; it is behind him in the next shot.
		float swell = smoothstep(seconds - 0.1, seconds, age);
		col += vec3(1.0, 0.75, 0.95) * exp(-abs(v) / (0.012 + 0.035 * swell)) * swell * 2.0;
	}
	ALBEDO = col * gain;
	ALPHA = 1.0;
}
