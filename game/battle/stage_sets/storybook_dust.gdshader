shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Dust that shoots out from under the rim of the giant seal (storybook.tscn, "Jets"), drawn as cut paper clouds in three
// tones. One card a puff, from tools/fx/make_storybook_seal.gd: CUSTOM0 = its way in turns, its start, its size and a
// number of its own. `share` runs from 0 to 1 over the whole life of the jets. Colours are linear.

instance uniform float share : instance_index(0) = 0.0;

uniform vec3 bright = vec3(1.5, 0.95, 0.5);
uniform vec3 middle = vec3(0.62, 0.3, 0.17);
uniform vec3 dark = vec3(0.17, 0.045, 0.05);
uniform float drawn_out = 1.9;   // how much longer than wide a fresh puff is
uniform float from = 9.2;        // metres from the middle, just under the rim
uniform float reach = 11.0;      // metres outward
uniform float rises = 4.2;       // metres
uniform float size = 1.35;       // metres, half a grown puff
uniform float life = 0.62;       // the share one puff lives
uniform float late = 0.38;       // the share after which the last one starts
uniform vec3 keep_free = vec3(0.0, 11.5, 3.4);  // x, z of the hero and the metres round her without dust

varying vec2 card;
varying float age;
varying float number;
varying float low;

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1, 0), vec2(127.1, 311.7)), dot(i + vec2(0, 1), vec2(127.1, 311.7)), dot(i + vec2(1, 1), vec2(127.1, 311.7)))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void vertex() {
	number = CUSTOM0.w;
	age = clamp((share - CUSTOM0.y * late) / life, 0.0, 1.0);
	float flown = 1.0 - pow(1.0 - age, 3.0);
	float angle = CUSTOM0.x * TAU;
	float out_there = from + reach * flown * (0.35 + 0.65 * number) * (1.0 - 0.45 * CUSTOM0.z);
	vec3 at = vec3(cos(angle) * out_there, 0.4 + rises * flown * age * (0.3 + CUSTOM0.z) + size * 0.25 * flown, sin(angle) * out_there);
	float grown = size * (0.35 + 0.65 * CUSTOM0.z) * smoothstep(0.0, 0.25, age) * (0.45 + 0.75 * flown);
	vec2 off = at.xz - keep_free.xy;
	grown *= smoothstep(keep_free.z * 0.6, keep_free.z, length(off));
	card = VERTEX.xy;
	vec4 ahead = VIEW_MATRIX * MODEL_MATRIX * vec4(at + vec3(cos(angle), 0.25, sin(angle)), 1.0);
	vec4 seen = VIEW_MATRIX * MODEL_MATRIX * vec4(at, 1.0);
	grown *= smoothstep(6.0, 12.0, -seen.z);  // none of it before the lens
	vec2 way = normalize(ahead.xy - seen.xy + vec2(1e-4, 0.0));
	vec2 off_card = way * VERTEX.x * mix(drawn_out, 1.0, age) + vec2(-way.y, way.x) * VERTEX.y;
	seen.xy += off_card * grown * length(MODEL_MATRIX[0].xyz);
	low = off_card.y;
	POSITION = (age <= 0.0 || age >= 1.0) ? vec4(2.0, 2.0, 2.0, 1.0) : PROJECTION_MATRIX * seen;
}

void fragment() {
	vec2 p = card + (vec2(noise(card * 2.4 + number * 40.0), noise(card * 2.4 + number * 70.0 + 9.0)) - 0.5) * 0.62;
	float d = length(p);
	float eaten = noise(card * 3.2 + number * 90.0 + vec2(0.0, -age * 1.5));
	if (d > 0.72 || eaten < smoothstep(0.35, 1.0, age) * 1.05) {
		discard;
	}
	// Lit from the blow: bright below and inward, dark on top.
	float light = 0.66 - low * 0.42 - d * 0.35 + 0.28 * (noise(card * 1.8 + number * 20.0) - 0.5) - age * 0.42;
	vec3 paint = mix(dark, middle, smoothstep(0.16, 0.22, light));
	ALBEDO = mix(paint, bright, smoothstep(0.50, 0.56, light));
}
