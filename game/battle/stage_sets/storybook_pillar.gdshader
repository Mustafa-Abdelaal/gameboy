shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The light that goes up when the seal has stamped the storybook shut (storybook.tscn, "Pillar"), and the wall of torn
// paper that runs outward from it ("Wave"). A tube: UV.x round it, UV.y from the floor (0) to its top (1), cut in hard
// steps like the rest of the paper world. Colours are linear.

instance uniform float grown : instance_index(0) = 0.0;   // 0 not there, 1 up to its top
instance uniform float gone : instance_index(1) = 0.0;    // 0 there, 1 torn away in strips

uniform vec3 core = vec3(3.6, 1.7, 0.4);
uniform vec3 body = vec3(1.2, 0.06, 0.035);
uniform vec3 edge = vec3(0.16, 0.004, 0.012);
uniform float strips = 17.0;
uniform float rush = 2.2;                 // tube lengths a second
uniform float ragged = 0.22;
uniform float core_share = 0.3;

varying float round_it;

float noise(float x) {
	float i = floor(x);
	return fract(sin(i * 91.7) * 43758.5);
}

void vertex() {
	round_it = UV.x;
}

void fragment() {
	float strip = noise(round_it * strips);
	float strip_fine = noise(round_it * strips * 3.0 + 40.0);
	if (UV.y > grown * (1.0 + ragged) - ragged * strip || strip_fine * 0.7 + strip * 0.3 < gone * 1.02 - 0.01) {
		discard;
	}
	float bands = fract(UV.y * (1.2 + strip) - TIME * rush * (0.7 + 0.6 * strip_fine) + strip * 5.0);
	float facing = abs(dot(normalize(NORMAL), VIEW));
	vec3 paint = mix(edge, body, step(0.28, facing));
	paint = mix(paint, core, step(1.0 - core_share * (0.4 + facing), bands) * step(0.2, facing));
	ALBEDO = paint;
}
