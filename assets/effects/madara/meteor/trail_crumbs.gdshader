shader_type spatial;
render_mode unshaded, fog_disabled;
// Small stones that break off the meteor and are left behind by it, for ever anew. One mesh of many stones: VERTEX = the stone round its own
// middle, UV and UV2 = its own numbers (make_meteor_parts.py).
uniform vec3 stone : source_color = vec3(0.36, 0.36, 0.33);
uniform float life = 2.6;
instance uniform vec3 stream = vec3(0.0, 0.2, 0.0);
instance uniform float amount = 1.0;

varying vec3 place;

void vertex() {
	float own = UV2.y;
	float clock = TIME / life + own;
	float age = fract(clock);
	float round_no = floor(clock);
	float turn = (UV2.x + round_no * 0.618) * TAU;
	float up = mix(-0.95, 0.45, fract(own * 7.31 + round_no * 0.37));
	vec3 out_ = vec3(cos(turn) * sqrt(1.0 - up * up), up, sin(turn) * sqrt(1.0 - up * up));
	vec3 middle = out_ * (0.97 + 0.22 * age * UV.x) + stream * life * age * mix(0.6, 1.7, UV.y);
	middle *= max(1.0, 0.99 / max(length(middle), 0.01));
	float spin = (UV.x * 5.0 + 1.5) * age * life + own * 40.0;
	vec3 axis = normalize(vec3(UV.x - 0.5, UV.y - 0.4, own - 0.5) + 0.001);
	vec3 v = VERTEX * smoothstep(0.0, 0.08, age) * (1.0 - smoothstep(0.75, 1.0, age)) * step(own, amount);
	v = v * cos(spin) + cross(axis, v) * sin(spin) + axis * dot(axis, v) * (1.0 - cos(spin));
	// a stone that comes right up to the camera would fill the picture as a plain box
	float near = distance((MODEL_MATRIX * vec4(middle, 1.0)).xyz, CAMERA_POSITION_WORLD) / length(MODEL_MATRIX[0].xyz);
	v *= smoothstep(0.35, 0.80, near);
	VERTEX = middle + v;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(cross(dFdx(place), dFdy(place)));
	vec3 eye = normalize(CAMERA_POSITION_WORLD - place);
	n *= sign(dot(n, eye));
	ALBEDO = stone * (0.30 + 0.35 * smoothstep(-0.6, 0.9, n.y) + 0.75 * max(dot(n, normalize(vec3(-0.55, 0.35, 0.60))), 0.0));
}
