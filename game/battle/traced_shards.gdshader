// A broken weapon (TracedWeapons): every triangle is a shard of its own that flies off, turns, becomes light and is gone.
// CUSTOM0.xyz is the middle of the shard, CUSTOM0.w its dice (0 to 1).
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled;

instance uniform float seconds = 0.0;
instance uniform float life = 1.0;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, hint_default_white;
uniform vec3 light_color : source_color = vec3(1.0);
uniform float energy = 1.0;
uniform float speed = 1.0;
uniform float turns = 1.0;
uniform float fall = 1.0;
uniform float light_at = 0.5;

varying float age;

vec3 way_of(float dice) {
	return normalize(vec3(fract(dice * 17.13), fract(dice * 41.71), fract(dice * 93.37)) * 2.0 - 1.0 + 0.001);
}

void vertex() {
	float dice = CUSTOM0.w;
	age = clamp(seconds / max(life * (0.55 + 0.45 * dice), 0.001), 0.0, 1.0);
	vec3 axis = way_of(fract(dice * 7.7));
	float turn = TAU * turns * seconds * (0.4 + dice);
	vec3 arm = VERTEX - CUSTOM0.xyz;
	arm = arm * cos(turn) + cross(axis, arm) * sin(turn) + axis * dot(axis, arm) * (1.0 - cos(turn));
	vec3 at = (MODEL_MATRIX * vec4(CUSTOM0.xyz + arm * (1.0 - age * age), 1.0)).xyz;
	float slowed = (1.0 - exp(-3.0 * seconds)) / 3.0; // fast at first, then the air holds it
	at += way_of(dice) * speed * (0.3 + 0.7 * fract(dice * 5.3)) * slowed;
	at.y -= 0.5 * fall * seconds * seconds;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	if (age >= 1.0) {
		discard;
	}
	float shine = smoothstep(0.0, light_at, age);
	ALBEDO = mix(texture(albedo_tex, UV).rgb, light_color * energy, shine);
	ALPHA = 1.0 - smoothstep(0.7, 1.0, age);
}
