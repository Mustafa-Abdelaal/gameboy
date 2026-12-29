shader_type spatial;
// The fire of the last blow as ONE mass: a heap of round billows, each one painted light in the middle and dark at its rim, white
// and yellow in the heart of the whole, orange further out, brown smoke at the end. One quad, its foot `foot` metres
// above its lower edge. `t` is seconds since it broke out.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float t;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec2 metres = vec2(46.0, 32.0);
uniform float foot = 4.0;
uniform vec2 reach = vec2(8.6, 7.6);     // half as wide, and as tall, as the heap gets
uniform float opens = 0.26;              // seconds it takes to grow
uniform float burns = 1.25;              // seconds until most of it is smoke
uniform vec3 white_hot : source_color = vec3(1.0, 0.95, 0.55);
uniform vec3 yellow : source_color = vec3(1.0, 0.7, 0.01);
uniform vec3 orange : source_color = vec3(1.0, 0.3, 0.0);
uniform vec3 red : source_color = vec3(0.6, 0.08, 0.0);
uniform vec3 smoke : source_color = vec3(0.16, 0.05, 0.03);
uniform float strength = 1.25;

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void fragment() {
	vec2 at = vec2((UV.x - 0.5) * metres.x, (1.0 - UV.y) * metres.y - foot);
	vec2 drift = vec2(0.0, -t * 0.16);
	vec2 torn = vec2(texture(noise, at * 0.034 + drift).r, texture(noise, at * 0.034 + vec2(0.37, 0.61) + drift).r) - 0.5;
	vec2 fine = vec2(texture(noise, at * 0.11 + drift * 1.5).r, texture(noise, at * 0.11 + vec2(0.71, 0.13) + drift * 1.5).r) - 0.5;
	// tongues that run outwards from the foot of the fire, and tear its outline into points
	vec2 from = at - vec2(0.0, 0.5);
	float way = atan(from.y, from.x) / TAU;
	float tongues = texture(noise, vec2(way * 7.0, length(from) * 0.045 - t * 0.7)).r - 0.5;
	vec2 p = at * (1.0 - tongues * 0.75) + torn * 4.6 + fine * 1.6;
	vec2 shred = vec2(texture(noise, at * 0.27 + drift * 2.5).r, texture(noise, at * 0.27 + vec2(0.23, 0.87) + drift * 2.5).r) - 0.5;
	p += shred * 1.5;
	float best = -100.0;
	float cover = 0.0;   // how deep inside the heap this place is: 0 on its outline
	float rim = 0.0;
	float lump_heat = 0.0;
	vec2 facing = vec2(0.0);
	for (int i = 0; i < 48; i++) {
		float n = float(i);
		float out_ = sqrt(fract(n * 0.7549 + 0.1));
		float turn = (fract(n * 0.61803 + 0.05) * 1.1 - 0.05) * PI;
		vec2 home = vec2(cos(turn) * reach.x, 0.9 + sin(turn) * reach.y) * out_;
		home *= mix(1.0, mix(0.72, 1.3, hash(n + 21.0)), out_);
		float size = mix(3.7, 1.7, out_);
		float born = hash(n + 2.2) * 0.1;
		if (i > 39) {          // the head that rises out of the top
			home = vec2((hash(n + 4.0) - 0.45) * 3.4, reach.y - 0.6 + float(i - 39) * 0.85);
			size = 2.7 - float(i - 39) * 0.13;
			born = 0.12 + hash(n) * 0.1;
			out_ = 0.95;
		} else if (i > 31) {   // low on both sides, thrown out along the ground
			home = vec2((i % 2 == 0 ? 1.0 : -1.0) * reach.x * (1.0 + hash(n + 4.0) * 0.55), 0.6 + hash(n + 6.0) * 1.6);
			size = 2.3;
			born = hash(n) * 0.06;
			out_ = 0.75;
		} else if (i > 23) {   // breaks out again out of the heap, so that it never stands still
			born = 0.18 + float(i - 24) * 0.075;
			out_ *= 0.6;
		}
		float age_ = t - born;
		if (age_ <= 0.0) {
			continue;
		}
		float grown = 1.0 - pow(1.0 - clamp(age_ / opens, 0.0, 1.0), 3.0);
		float swell = grown * (0.94 + 0.2 * age_);
		size *= mix(0.8, 1.2, hash(n + 3.1)) * swell;
		home = home * mix(0.35, 1.0, swell) + vec2(0.0, age_ * (0.6 + 1.6 * hash(n + 5.0)));
		vec2 off = p - home;
		float d = length(off) / max(size, 0.001);
		cover = max(cover, 1.0 - d);
		if (d < 1.0) {
			float height = sqrt(1.0 - d * d) * size + (1.0 - out_) * 2.2 + hash(n + 1.9) * 2.4 + (i > 23 && i < 32 ? 2.0 : 0.0);
			if (height > best) {
				best = height;
				rim = d;
				lump_heat = 1.0 - out_ + (hash(n + 11.0) - 0.5) * 0.35 + 0.35 * (1.0 - smoothstep(0.0, 0.35, age_));
				facing = off / max(size, 0.001);
			}
		}
	}
	if (best < -50.0) {
		discard;
	}
	float age = clamp(t / burns, 0.0, 1.0);
	float grain = texture(noise, at * 0.2 + drift * 2.0).r - 0.5;
	// a billow glows in its middle and below, and goes dark along its upper rim: that is what makes it read as round
	float heat = 0.46 + lump_heat * 0.42 - pow(rim, 3.0) * 0.34 - facing.y * 0.1 + grain * 0.7 + tongues * 0.95;
	heat += 0.8 * exp(-pow(length((at - vec2(0.0, 2.2)) * vec2(0.8, 1.0)) / 4.2, 2.0));   // the white heart
	heat -= (1.0 - smoothstep(0.0, 0.3, cover)) * 0.2;
	heat -= max(at.y - 6.0, 0.0) * 0.04 + age * age * 0.62;
	heat += (1.0 - smoothstep(0.0, 0.2, t)) * 0.6;
	heat = max(heat, 0.24 * (1.0 - smoothstep(0.3, 0.8, t)));   // no soot on its outline while it is young
	vec3 color = mix(smoke, red, smoothstep(0.05, 0.2, heat));
	color = mix(color, orange * 1.05, smoothstep(0.2, 0.42, heat));
	color = mix(color, yellow * 1.15, smoothstep(0.52, 0.8, heat));
	color = mix(color, white_hot * strength * 1.6, smoothstep(0.98, 1.4, heat));
	ALBEDO = color;
	float ragged = cover + (shred.x + shred.y + tongues * 1.6) * 0.55;   // the outline is eaten away in rags
	ALPHA = smoothstep(0.05, 0.17, ragged) * (1.0 - smoothstep(0.75, 1.0, age) * smoothstep(0.35, 0.7, grain + 0.5 + rim * 0.3));
}
