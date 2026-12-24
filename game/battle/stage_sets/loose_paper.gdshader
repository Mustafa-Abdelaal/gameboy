shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Loose paper, petals, splinters of glass and confetti in one mesh (tools/fx/make_finale_meshes.gd): the vertex
// shader works out where each piece is from `share` alone (0 = the blow, 1 = all gone), so it can be stopped, slowed
// and wound back like a clip. Each piece has a light and a dark side with a hard border. Colours are linear.

instance uniform float share : instance_index(0) = 0.0;

uniform vec3 tones[12];                 // paper, its edge, writing, petal, its core, red, gold and night glass, ember, confetti, pale confetti, ash
uniform float thrown = 1.0;             // 1: thrown out of the middle. 0: falls past its place like snow
uniform float drag = 4.5;               // how soon the throw is spent
uniform float from_height = 0.7;
uniform vec4 falls = vec4(2.2, 1.8, 3.0, -0.6);     // metres at the end: page, leaf or petal, splinter, spark
uniform vec4 sways = vec4(0.35, 0.3, 0.0, 0.15);    // metres to each side
uniform float snow_fall = 2.2;
uniform float bend = 1.1;               // how much a page curls
uniform float petal_curl = 3.0;         // how much a petal curls from foot to top
uniform vec3 light_from = vec3(-0.4, 0.8, 0.45);    // in the world
uniform float dark_side = 0.42;
uniform float glint = 2.6;              // glass and gold that turn past the light
uniform float glint_from = 0.93;
uniform float near_gone = 1.2;          // a piece this near the camera is not drawn
uniform float near_full = 2.6;

varying flat vec3 tone;
varying flat float shines;
varying vec3 at_world;

mat3 turned(vec3 axis, float angle) {
	float c = cos(angle);
	float s = sin(angle);
	vec3 a = axis * (1.0 - c);
	return mat3(vec3(c + a.x * axis.x, a.x * axis.y + s * axis.z, a.x * axis.z - s * axis.y),
			vec3(a.y * axis.x - s * axis.z, c + a.y * axis.y, a.y * axis.z + s * axis.x),
			vec3(a.z * axis.x + s * axis.y, a.z * axis.y - s * axis.x, c + a.z * axis.z));
}

void vertex() {
	int kind = int(CUSTOM2.y + 0.5);
	int which = int(CUSTOM2.x + 0.5);
	float own = CUSTOM0.w;
	float life = (share - CUSTOM2.z) / max(CUSTOM2.w - CUSTOM2.z, 0.001);
	float there = step(0.0001, life) * step(life, 0.9999);
	float t = clamp(life, 0.0, 1.0);
	vec3 middle;
	float opens = smoothstep(0.0, 0.04, t);
	if (thrown > 0.5) {
		float out_now = (1.0 - exp(-drag * t)) / (1.0 - exp(-drag));
		middle = vec3(0.0, from_height, 0.0) * (1.0 - out_now) + CUSTOM0.xyz * out_now;
		middle.y = max(middle.y - falls[kind] * t * t, 0.03);
	} else {
		middle = CUSTOM0.xyz + vec3(0.0, snow_fall * (0.5 - t), 0.0);
		middle.y = max(middle.y, 0.02);
		opens = smoothstep(0.0, 0.12, t);
	}
	float swing = (t * 3.0 + own) * TAU;
	middle += vec3(sin(swing), 0.25 * cos(swing * 2.0), cos(swing * 0.8 + own * 9.0)) * sways[kind] * t;
	float far = length((MODELVIEW_MATRIX * vec4(middle, 1.0)).xyz);
	float size = there * opens * (1.0 - smoothstep(0.72, 1.0, t)) * smoothstep(near_gone, near_full, far);
	vec3 v = VERTEX;
	vec3 n = vec3(0.0, 0.0, 1.0);
	if (kind == 0) {  // a page curls and flaps
		float curl = bend * sin(swing + own * 20.0);
		v.z += curl * v.y * v.y;
		n = normalize(vec3(0.0, -2.0 * curl * v.y, 1.0));
	}
	if (which == 3) {  // a petal: one soft curl that stays
		v.z += petal_curl * v.y * v.y;
		n = normalize(vec3(0.0, -2.0 * petal_curl * v.y, 1.0));
	}
	float turns = length(CUSTOM1.xyz);
	float spun = thrown > 0.5 ? (1.0 - exp(-2.5 * t)) : t;
	mat3 spin = turned(CUSTOM1.xyz / max(turns, 0.001), (turns * spun + own) * TAU);
	VERTEX = middle + spin * v * size;
	NORMAL = spin * n;
	at_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tone = tones[which];
	shines = (which >= 5 && which <= 7) || which >= 9 && which <= 10 ? 1.0 : 0.0;
}

void fragment() {
	vec3 n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	float toward = abs(dot(n, normalize(light_from))) ;
	vec3 colour = tone * (toward > 0.45 ? 1.0 : dark_side);
	vec3 eye = normalize(CAMERA_POSITION_WORLD - at_world);
	float flash = abs(dot(n, normalize(normalize(light_from) + eye)));
	ALBEDO = mix(colour, tone * glint + 0.25, step(glint_from, flash) * shines);
}
