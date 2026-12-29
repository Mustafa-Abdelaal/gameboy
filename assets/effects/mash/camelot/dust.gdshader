shader_type spatial;
// A puff of stone dust that looks at the camera: ragged by noise, thins out from its edge while it fades (COLOR.a), and
// melts into the floor, so neither its square nor a cut line at the ground ever shows.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 colour : source_color = vec4(0.5, 0.56, 0.7, 1.0);
uniform vec4 lit : source_color = vec4(0.8, 0.9, 1.0, 1.0);  // the side the light on the floor reaches
uniform float strength = 0.7;

varying float seed;
varying vec3 place;

void vertex() {
	seed = INSTANCE_CUSTOM.z;
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
	place = (INV_VIEW_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	vec3 q = fract(mod(p, 64.0).xyx * 0.1031);  // no sin(): its rounding cut straight lines into the puffs
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV - 0.5;
	float turn = seed * 6.2831;
	vec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p + seed * 37.0;
	float ragged = cloud(q * 5.0) * 0.55 + cloud(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * q * 11.0) * 0.3 + cloud(q * 23.0) * 0.15;
	float body = clamp(1.0 - length(p) * 2.0, 0.0, 1.0);
	float thick = smoothstep(0.0, 0.55, body * (0.5 + ragged) - (1.0 - COLOR.a) * 0.55);
	float low = exp(-max(place.y, 0.0) * 1.6);
	ALBEDO = mix(colour.rgb, lit.rgb, low * (0.35 + 0.65 * ragged)) * COLOR.rgb;
	ALPHA = thick * strength * COLOR.a * smoothstep(0.0, 0.18, place.y);
}
