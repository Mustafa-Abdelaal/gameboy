shader_type spatial;
// The black floor of Lord Camelot with the light on it: a blue pool under Mash, the white where the shield stands, and the ring that runs out from the blow.
render_mode unshaded, shadows_disabled, fog_disabled;

uniform float blue = 0.0;
uniform float white = 0.0;
uniform float reach = 2.2;  // metres the blue pool reaches
uniform float wave = 0.0;   // metres the ring has run out (0 = no ring)
uniform float circuit = 0.0;  // the bright lines that run over the floor when the circle opens
uniform vec2 stands = vec2(0.0, 0.65);  // where the shield stands

varying vec2 at;

void vertex() {
	at = VERTEX.xz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float far = length(at);
	float grain = 0.65 + 0.7 * cloud(at * 2.3 + TIME * 0.15) * cloud(at * 6.0 - TIME * 0.1);
	vec3 colour = vec3(0.01, 0.12, 0.62) * blue * exp(-far * far / (reach * reach)) * grain;
	float foot = length((at - stands) * vec2(1.0, 1.3));
	colour += vec3(0.85, 0.95, 1.0) * white * (exp(-foot * foot * 3.2) * 1.6 + exp(-foot * foot * 0.6) * 0.25);
	if (wave > 0.0) {
		float out_ = length(at - stands) - wave;
		float ring = exp(-pow(out_ * (out_ > 0.0 ? 9.0 : 2.4), 2.0)) * exp(-wave * 0.28) * 2.6;  // a sharp front, a soft tail
		colour += vec3(0.28, 0.62, 1.0) * ring;
	}
	if (circuit > 0.0) {
		vec2 cell = floor(at / 1.1);
		vec2 in_cell = fract(at / 1.1) - 0.5;
		float kind = hash(cell);
		float away = kind < 0.35 ? abs(in_cell.x) : kind < 0.7 ? abs(in_cell.y) : abs(abs(in_cell.x) + abs(in_cell.y) - 0.5) * 0.7;
		float wide = fwidth(at.x) + fwidth(at.y);
		float line = 1.0 - smoothstep(0.012, 0.012 + 0.7 * wide, away);
		colour += vec3(0.1, 0.55, 1.0) * line * circuit * exp(-far * 0.33) * smoothstep(0.8, 1.8, far);
	}
	ALBEDO = colour;
}
