shader_type spatial;
// The white stone of Lord Camelot, and the dark violet cloth on it. The soft shading in the corners is baked into the mesh:
// COLOR.a says how open a spot is (1 = open, 0 = deep in a crevice). So the stone keeps its form under any light, and the sun's own
// hard shadow is only laid on lightly.
render_mode specular_disabled, cull_back;

uniform sampler2D stone_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float stone_metres = 3.0;
uniform float stone_strength = 0.12;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 crevice_color : source_color = vec3(0.33, 0.37, 0.47); // what the stone is multiplied with where the baked shading is darkest
uniform float open_low = 0.1;    // baked value that counts as fully dark
uniform float open_high = 0.95;   // baked value that counts as fully open
uniform vec3 shade_color : source_color = vec3(0.70, 0.73, 0.80); // the side turned from the light
uniform float cast_shadow = 0.35; // how strong the sun's thrown shadows are (1 = as thrown)
uniform float joint_strength = 0.16; // the thin lines between the blocks
uniform float joint_top = 5.6;
uniform vec3 cloth_glow : source_color = vec3(0.23, 0.26, 0.64); // the cloudy pattern in the violet cloth
instance uniform float formed = 1000.0; // up to this height (metres) the part is built, out of blocks of light; 1000 = finished stone
uniform float foot_fade = 0.0;    // metres over which the wall's foot sinks into black (0 = off)

varying vec3 at;
varying vec3 facing;
varying vec4 paint;

void vertex() {
	at = VERTEX;
	facing = NORMAL;
	paint = vec4(pow(COLOR.rgb, vec3(2.2)), COLOR.a);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// 1 on a line of `wide` metres, 0 beside it, and softened when it is smaller than a pixel
float seam(float away, float wide, float pixel) {
	float w = max(wide, pixel);
	return (1.0 - smoothstep(0.5 * w, 0.5 * w + pixel, away)) * min(wide / w, 1.0);
}

void fragment() {
	vec3 w = pow(abs(facing), vec3(6.0));
	w /= w.x + w.y + w.z;
	vec3 p = at / stone_metres;
	float grain = texture(stone_map, p.zy).r * w.x + texture(stone_map, p.xz).r * w.y + texture(stone_map, p.xy).r * w.z;
	vec3 colour = max(paint.rgb, vec3(0.0));
	float cloth = smoothstep(2.4, 4.0, colour.b / (colour.r + 0.004));
	float stone = smoothstep(0.55, 0.7, colour.r) * smoothstep(0.7, 0.85, colour.b / (colour.r + 0.004));

	// blocks: level lines everywhere below the trim, upright ones only on the plain wall behind the pillars
	float row = at.y / 0.58;
	float level = abs(fract(row + 0.5) - 0.5) * 0.58;
	float along = (at.x + 0.45 * mod(floor(row), 2.0)) / 0.9;
	float upright = abs(fract(along + 0.5) - 0.5) * 0.9;
	float wall = step(0.9, facing.z) * step(at.z, 0.03);
	float joint = max(seam(level, 0.014, fwidth(at.y)) * mix(1.0, 0.45, wall), seam(upright, 0.010, fwidth(at.x)) * wall * 0.45);
	joint *= stone * step(abs(facing.y), 0.5) * step(0.5, at.y) * step(at.y, joint_top);

	vec2 q = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * vec2(at.x + at.z, at.y);
	q += 0.10 * vec2(cloud(q * 5.0 + 3.0), cloud(q * 5.0 + 31.0));
	float haze = cloud(q * 9.0) * 0.55 + cloud(q.yx * 19.0 + 9.0) * 0.3 + cloud(q * 41.0) * 0.15;
	colour = mix(colour, cloth_glow, cloth * smoothstep(0.38, 0.8, haze) * 0.6);
	colour *= max(1.0 + (grain - 0.5) * 2.0 * stone_strength, 0.0) * (1.0 - joint * joint_strength * 2.0);

	float open = clamp((paint.a - open_low) / (open_high - open_low), 0.0, 1.0);
	open *= mix(0.72, 1.0, smoothstep(-1.0, 0.3, facing.y));
	colour *= mix(crevice_color, vec3(1.0), open);
	if (foot_fade > 0.0) {
		colour *= smoothstep(0.0, foot_fade, at.y);
	}
	vec3 block = floor(at / 0.42 + 0.01);
	float turn_of_block = at.y + 2.2 * hash(vec2(block.x + 7.0 * block.z, block.y));
	if (turn_of_block > formed) {
		discard;
	}
	EMISSION = mix(vec3(0.02, 0.3, 0.9), vec3(0.75, 1.05, 1.3), smoothstep(1.4, 0.2, formed - turn_of_block)) * smoothstep(3.0, 0.2, formed - turn_of_block);
	ALBEDO = colour * tint;
	ROUGHNESS = 1.0;
}

void light() {
	float turn = dot(NORMAL, LIGHT);
	float side = smoothstep(-0.25, 0.75, turn);
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += mix(shade_color, vec3(1.0), side * mix(1.0, ATTENUATION, cast_shadow)) * LIGHT_COLOR / PI;
	} else {
		DIFFUSE_LIGHT += side * ATTENUATION * LIGHT_COLOR / PI;
	}
}
