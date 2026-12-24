shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
// The paper of Alice's pop-up storybook arena: floor, walls and sky (content/presentation/stage_sets/). One mesh holds
// many flat pieces; the numbers of each piece come with its vertices (tools/fx/make_storybook_meshes.gd):
//   CUSTOM0 = the middle of its panel's fold line on the floor, and when it starts (a share of `unfold`)
//   CUSTOM1 = the middle of the loose piece, and a number of its own between 0 and 1
//   CUSTOM2 = the middle of the gear it belongs to, and that gear's turns a second (0 = no gear: the point it opens from)
//   CUSTOM3 = how its part comes: 0 folds up with its panel, above 0 the same with a second fold at that height,
//             below 0 = -(way * 100 + metres): way 0 slides up out of the page, 1 falls into place, 2 opens from a point;
//             then its order (on a crack: when it reaches here, 0 to 1, over 1 only when it breaks; on a glowing line:
//             when it lights up), its tone, and the panel's height
//   UV.x    = 1 on a crack, UV.y = 1 on a glowing line; NORMAL = the panel's front
// An AnimationPlayer moves the numbers below. Colours are linear.

instance uniform float unfold : instance_index(0) = 0.0;  // 0 nothing there yet, 1 it all stands
instance uniform float crack : instance_index(1) = 0.0;   // 0 whole, 1 cracks all over
instance uniform float burst : instance_index(2) = 0.0;   // 0 whole, 1 every piece is gone
instance uniform float charge : instance_index(3) = 0.0;  // 1: the stars are out, the gears race, red light from the seal
instance uniform float press : instance_index(4) = 0.0;   // 1: the floor has given way under the seal, the walls lie flat
instance uniform float lamplit : instance_index(5) = 0.0; // 1: warm, clear storybook light over everything

uniform vec3 tones[20];
uniform vec3 glass[5];                  // what the pieces turn into when it breaks: stained glass
uniform vec3 crack_line = vec3(5.0, 3.0, 0.7);
uniform vec3 glass_flash = vec3(4.0, 2.6, 1.0);
uniform int comes_as = 0;               // 0 panels that fold up, 1 floor tiles that flip over, 2 sky tiles that snap in
uniform float comes_in = 0.28;          // the share of `unfold` one piece needs
uniform float overshoot = 1.7;
uniform float second_fold_lag = 0.35;
uniform float shaded_until = 0.45;      // a panel is in the dark until it stands this far up
uniform float shade = 0.4;
uniform float light_share = 0.35;       // how much of the colour waits for the arena's light (and takes shadows)
uniform float twinkle = 0.35;
uniform float twinkle_speed = 0.5;
uniform float reach = 1.4;              // how far a piece flies, as a share of its distance from the middle
uniform float lift = 5.0;               // metres up
uniform float turns = 1.3;
uniform float gone_from = 0.35;          // the share of `burst` from which its pieces shrink away
uniform float gone_by = 1.0;            // and by which they are gone
uniform vec3 blast_from = vec3(0.0, 1.0, 0.0);
uniform float clear_margin = 1.5;       // metres before a panel the camera stands when it begins to fold away
uniform bool one_sided = false;
uniform float lens_free = 2.6;          // metres round the camera that stay free of flying pieces
uniform float wave = 0.0;               // the share of `burst` the break needs to run from the middle to the sky
uniform float wave_far = 17.0;          // metres
uniform float lights_after = 0.09;      // the share of `unfold` in which the lines of a standing panel light up
uniform vec3 unlit = vec3(0.05, 0.03, 0.035);
uniform vec3 edge_flash = vec3(2.6, 1.45, 0.4);  // runs up the gold edges when a part has clicked into place
uniform float stars_go_out = 1.0;       // the share of the glowing things that goes dark in the charge
uniform float dark = 0.3;               // what is left of the colours at full charge
uniform vec3 seal_light = vec3(0.9, 0.05, 0.035);
uniform float seal_reach = 15.0;        // metres
uniform float seal_radius = 7.4;        // of its shadow on the floor
uniform float gears_race = 3.0;         // seconds of turning the charge adds
uniform float tremble = 0.03;           // metres
uniform float sinks = 0.9;              // metres
uniform float leans = 0.16;
uniform vec2 hero_at = vec2(0.0, 11.5);  // x, z: the floor under her feet doesn't bulge
uniform float hero_free = 4.0;          // metres
uniform vec3 lamplight = vec3(1.0, 0.62, 0.3);   // how much brighter the lamplight makes the colours
uniform float lamp_reach = 26.0;        // metres

varying flat float number;
varying flat float tone_id;
varying flat float is_crack;
varying flat float glows;
varying flat float stands;
varying flat float opened;    // 1: the panel has finished unfolding
varying float order;
varying flat float since;     // the share of `unfold` since its part stood
varying vec3 at;              // where it is, in metres round the middle
varying float level;          // how high on its panel, 0 to 1
varying flat float rising;    // 1: still coming up out of the page

vec3 turned(vec3 v, vec3 axis, float angle) {
	return v * cos(angle) + cross(axis, v) * sin(angle) + axis * dot(axis, v) * (1.0 - cos(angle));
}

// 0 to 1 with a push beyond and back.
float springy(float t) {
	float b = t - 1.0;
	return 1.0 + (overshoot + 1.0) * b * b * b + overshoot * b * b;
}

void vertex() {
	vec3 hinge = CUSTOM0.xyz;
	vec3 middle = CUSTOM1.xyz;
	vec3 front = NORMAL;
	number = CUSTOM1.w;
	order = CUSTOM3.y;
	tone_id = CUSTOM3.z;
	is_crack = UV.x;
	glows = UV.y;
	float t = clamp((unfold - CUSTOM0.w) / comes_in, 0.0, 1.0);
	stands = t;
	opened = step(0.999, t);
	since = unfold - CUSTOM0.w - comes_in;
	level = VERTEX.y / max(CUSTOM3.w, 0.1);
	rising = 0.0;
	vec3 v = VERTEX;
	float way = CUSTOM3.x < 0.0 ? floor(-CUSTOM3.x / 100.0) : -1.0;
	float metres = way >= 0.0 ? -CUSTOM3.x - way * 100.0 : 0.0;

	if (CUSTOM2.w != 0.0) {
		float angle = (TIME + charge * charge * gears_race) * CUSTOM2.w * TAU;
		v = CUSTOM2.xyz + turned(v - CUSTOM2.xyz, front, angle);
		middle = CUSTOM2.xyz + turned(middle - CUSTOM2.xyz, front, angle);
	}

	// Breaking comes before folding, so it works in any position.
	if (burst > 0.0) {
		float reached = burst * (1.0 + wave) - wave * min(length(CUSTOM1.xz) / wave_far, 1.0);
		float mine = clamp(reached * (1.15 - 0.15 * number), 0.0, 1.0);
		float flown = 1.0 - pow(1.0 - mine, 2.6);
		vec3 axis = normalize(vec3(sin(number * 40.0), cos(number * 23.0), sin(number * 71.0) + 0.3));
		float left = 1.0 - smoothstep(gone_from + 0.35 * (gone_by - gone_from) * fract(number * 7.3), gone_by, mine);
		vec3 away = middle - blast_from;
		vec3 flies_to = middle + away * reach * flown * (0.5 + number) + vec3(0.0, lift * flown * (0.3 + fract(number * 3.7)), 0.0);
		// A piece that comes at the lens is gone before it covers the picture.
		left *= smoothstep(lens_free, lens_free * 2.0, distance((MODEL_MATRIX * vec4(flies_to, 1.0)).xyz, CAMERA_POSITION_WORLD));
		v = turned((v - middle) * left, axis, flown * turns * TAU * (number - 0.5) * 2.0);
		front = turned(front, axis, flown * turns * TAU * (number - 0.5) * 2.0);
		middle = flies_to;
		v += middle;
	}

	if (comes_as == 0) {
		vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL));
		if (CUSTOM3.x > 0.0 && t < 1.0 && VERTEX.y > CUSTOM3.x) {
			float late = clamp((t - second_fold_lag) / (1.0 - second_fold_lag), 0.0, 1.0);
			vec3 crease = vec3(hinge.x, CUSTOM3.x, hinge.z);
			v = crease + turned(v - crease, side, (1.0 - springy(late)) * 2.7);
		} else if (way == 0.0 && t < 1.0) {
			v.y -= metres * (1.0 - springy(t));
			rising = 1.0;
		} else if (way == 1.0 && t < 1.0) {
			// It falls, jumps up a hand's breadth and locks.
			float fall = min(t / 0.6, 1.0);
			float hop = t > 0.6 ? sin((t - 0.6) / 0.4 * PI) * 0.045 : 0.0;
			v.y += metres * (1.0 - fall * fall + hop);
		} else if (way == 2.0 && t < 1.0) {
			v = CUSTOM2.xyz + (v - CUSTOM2.xyz) * vec3(springy(t), springy(min(t * 1.4, 1.0)), springy(t));
		}
		// Out of the camera's way: a panel between it and the middle folds back until the view passes over it.
		vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
		float far = length(hinge.xz);
		vec2 out_dir = hinge.xz / max(far, 0.01);
		float eye_out = dot(eye.xz, out_dir);
		float seen_over = eye.y * far / max(eye_out, 0.01);
		float in_way = smoothstep(far - clear_margin - 1.0, far - clear_margin, eye_out)
				* (1.0 - smoothstep(0.75, 1.0, abs(dot(eye.xz, vec2(-out_dir.y, out_dir.x))) / max(eye_out, 0.01)));
		float free = asin(clamp(seen_over * 0.7 / max(CUSTOM3.w, 0.1), 0.02, 1.0)) / (PI * 0.5);
		float up = (way >= 0.0 ? 1.0 : springy(t)) * mix(1.0, free, in_way * step(burst, 0.0)) * (1.0 - leans * press);
		stands = way >= 0.0 ? up : min(t, up);
		float angle = (up - 1.0) * PI * 0.5;  // below 1 it lies back, away from the middle
		v = hinge + turned(v - hinge, side, angle);
		front = turned(front, side, angle);
		v.y += 0.02 * (1.0 - up);
	} else if (comes_as == 1) {
		vec3 axis = normalize(vec3(cos(number * TAU), 0.0, sin(number * TAU)));
		vec3 own = CUSTOM1.xyz;
		if (t < 1.0 && burst <= 0.0) {
			v = own + turned(v - own, axis, (1.0 - springy(t)) * PI) + vec3(0.0, sin(t * PI) * 0.35, 0.0);
		}
		// The charge shakes it; under the seal it gives way and the ring around bulges up.
		float out_there = length(VERTEX.xz);
		v.y += sin(TIME * 47.0 + number * 60.0) * tremble * charge * step(0.001, 1.0 - burst);
		float under = 1.0 - smoothstep(seal_radius * 0.9, seal_radius * 1.05, out_there);
		float ring = smoothstep(seal_radius, seal_radius * 1.1, out_there) * (1.0 - smoothstep(seal_radius * 1.15, seal_radius * 1.7, out_there));
		ring *= smoothstep(hero_free * 0.6, hero_free, distance(VERTEX.xz, hero_at));
		v.y += press * sinks * (ring * (0.5 + number) - under * (0.7 + 0.5 * number));
	} else {
		vec3 own = CUSTOM1.xyz;
		if (t < 1.0 && burst <= 0.0) {
			v = own + (v - own) * springy(t);
		}
	}
	if (t <= 0.0) {
		v = vec3(0.0, -50.0, 0.0);
	}
	at = v;
	VERTEX = v;
	NORMAL = front;
}

void fragment() {
	// A standing panel seen from behind isn't drawn, so a camera outside the arena looks in like into a doll's house.
	if (((one_sided || opened > 0.5) && !FRONT_FACING && burst <= 0.0) || burst >= 1.0 || (rising > 0.5 && at.y < 0.0)) {
		discard;
	}
	vec3 paper = tones[int(tone_id + 0.5)];
	float pulse = 1.0 + twinkle * sin(TIME * twinkle_speed * TAU * (0.6 + number) + number * 50.0);
	paper *= mix(1.0, pulse, glows);
	if (glows > 0.5 && is_crack < 0.5) {
		// Its lines light up one after the other once the panel stands, and go out one by one in the charge.
		float lit = smoothstep(0.0, 0.02, since - order * lights_after);
		paper = mix(unlit, paper * (1.0 + 1.5 * (1.0 - smoothstep(0.02, 0.07, since - order * lights_after))), lit);
		float left = number * 0.85 + 0.05 - charge;
		float out_now = stars_go_out * step(left, 0.0);
		paper = mix(paper * (1.0 + 2.0 * stars_go_out * (1.0 - smoothstep(0.0, 0.08, left)) * step(0.001, charge)), unlit * 0.3, out_now);
	}
	if (is_crack > 0.5) {
		if (order > crack && burst <= 0.0) {
			discard;
		}
		paper = crack_line * (1.0 + 2.0 * (1.0 - smoothstep(0.0, 0.12, crack - order)));
	} else {
		if (!FRONT_FACING && !one_sided) {
			paper = tones[15];
		}
		paper *= stands < shaded_until ? shade : 1.0;
		bool gold = tone_id > 3.5 && tone_id < 4.5;
		if (gold && since > 0.0 && comes_as == 0) {
			paper = mix(paper, edge_flash, 1.0 - smoothstep(0.05, 0.12, abs(level + 0.05 - since * 16.0)));
		}
		paper *= 1.0 + lamplight * lamplit * (1.0 - charge) * (1.0 - smoothstep(0.2, 1.0, length(at) / lamp_reach));
		// The seal over the book takes the light away and gives its own.
		float from_middle = length(at.xz);
		vec3 red = seal_light * (0.12 + dot(paper, vec3(0.4))) * (1.0 - smoothstep(0.35, 1.0, length(at) / seal_reach));
		float shadow = comes_as == 1 ? 1.0 - smoothstep(0.9, 1.0, from_middle / (seal_radius * max(charge, 0.01))) : 0.0;
		paper = mix(paper, paper * dark + (glows > 0.5 ? vec3(0.0) : red), charge);
		paper *= mix(1.0, 0.22, shadow * step(0.001, charge) * step(burst, 0.0));
		float broken = smoothstep(0.0, 0.08, burst);
		vec3 pane = glass[int(floor(number * 4.99))];
		vec3 n = normalize(NORMAL) * (FRONT_FACING ? 1.0 : -1.0);
		pane = mix(pane, glass_flash, step(0.93, dot(n, normalize(vec3(-0.4, 0.5, 0.75)))));
		paper = mix(paper, pane * mix(0.45, 0.95, step(0.5, fract(number * 13.0))), broken * (glows > 0.5 ? 0.0 : 0.85));
	}
	float waits = light_share * (1.0 - max(glows, is_crack)) * (1.0 - step(0.0001, burst));
	ALBEDO = paper * waits;
	EMISSION = paper * (1.0 - waits);
	ROUGHNESS = 1.0;
}

void light() {
	// Two flat steps: in the light or in a shadow.
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * smoothstep(0.35, 0.45, ATTENUATION) * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);
}
