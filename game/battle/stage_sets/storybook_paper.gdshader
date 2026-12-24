shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
// The paper of Alice's pop-up storybook arena: floor, walls and sky (content/presentation/stage_sets/). One mesh holds
// many flat pieces; the numbers of each piece come with its vertices (tools/fx/make_storybook_meshes.gd):
//   CUSTOM0 = the middle of its panel's fold line on the floor, and when it starts (a share of `unfold`)
//   CUSTOM1 = the middle of the loose piece, and a number of its own between 0 and 1
//   CUSTOM2 = the middle of the gear it belongs to, and that gear's turns a second (0 = no gear)
//   CUSTOM3 = the height of a second fold (0 = none), when a crack reaches it (0 to 1; over 1: only when it breaks),
//             its tone, and the panel's height
//   UV.x    = 1 on a crack, UV.y = 1 on a glowing line; NORMAL = the panel's front
// An AnimationPlayer moves the four numbers below. Colours are linear.

instance uniform float unfold : instance_index(0) = 0.0;  // 0 nothing there yet, 1 it all stands
instance uniform float crack : instance_index(1) = 0.0;   // 0 whole, 1 cracks all over
instance uniform float burst : instance_index(2) = 0.0;   // 0 whole, 1 every piece is gone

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

varying flat float number;
varying flat float tone_id;
varying flat float is_crack;
varying flat float glows;
varying flat float stands;
varying flat float opened;    // 1: the panel has finished unfolding
varying float order;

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
	vec3 v = VERTEX;

	if (CUSTOM2.w != 0.0) {
		float angle = TIME * CUSTOM2.w * TAU;
		v = CUSTOM2.xyz + turned(v - CUSTOM2.xyz, front, angle);
		middle = CUSTOM2.xyz + turned(middle - CUSTOM2.xyz, front, angle);
	}

	// Breaking comes before folding, so it works in any position.
	if (burst > 0.0) {
		float mine = clamp(burst * (1.15 - 0.15 * number), 0.0, 1.0);
		float flown = 1.0 - pow(1.0 - mine, 2.6);
		vec3 axis = normalize(vec3(sin(number * 40.0), cos(number * 23.0), sin(number * 71.0) + 0.3));
		float left = 1.0 - smoothstep(gone_from + 0.35 * (gone_by - gone_from) * fract(number * 7.3), gone_by, mine);
		v = turned((v - middle) * left, axis, flown * turns * TAU * (number - 0.5) * 2.0);
		front = turned(front, axis, flown * turns * TAU * (number - 0.5) * 2.0);
		vec3 away = middle - blast_from;
		middle += away * reach * flown * (0.5 + number) + vec3(0.0, lift * flown * (0.3 + fract(number * 3.7)), 0.0);
		v += middle;
	}

	if (comes_as == 0) {
		vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL));
		if (CUSTOM3.x > 0.0 && t < 1.0 && VERTEX.y > CUSTOM3.x) {
			float late = clamp((t - second_fold_lag) / (1.0 - second_fold_lag), 0.0, 1.0);
			vec3 at = vec3(hinge.x, CUSTOM3.x, hinge.z);
			v = at + turned(v - at, side, (1.0 - springy(late)) * 2.7);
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
		float up = springy(t) * mix(1.0, free, in_way * step(burst, 0.0));
		stands = min(t, up);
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
	} else {
		vec3 own = CUSTOM1.xyz;
		if (t < 1.0 && burst <= 0.0) {
			v = own + (v - own) * springy(t);
		}
	}
	if (t <= 0.0) {
		v = vec3(0.0, -50.0, 0.0);
	}
	VERTEX = v;
	NORMAL = front;
}

void fragment() {
	// A standing panel seen from behind isn't drawn, so a camera outside the arena looks in like into a doll's house.
	if (((one_sided || opened > 0.5) && !FRONT_FACING && burst <= 0.0) || burst >= 1.0) {
		discard;
	}
	vec3 paper = tones[int(tone_id + 0.5)];
	float pulse = 1.0 + twinkle * sin(TIME * twinkle_speed * TAU * (0.6 + number) + number * 50.0);
	paper *= mix(1.0, pulse, glows);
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
