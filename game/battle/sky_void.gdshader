shader_type sky;
// No TIME: the radiance map (the light the sky gives) is built once (sky shader doc, 4.8). The clouds pass through a
// global parameter, which does not build it again.
global uniform float stage_sky_turn;  // degrees the clouds have passed (StageAmbienceView); 0 = still
uniform vec3 top_color : source_color = vec3(0.005, 0.006, 0.012);
uniform vec3 horizon_color : source_color = vec3(0.05, 0.07, 0.11);
uniform vec3 bottom_color : source_color = vec3(0.0, 0.0, 0.0);
uniform vec3 band_color : source_color = vec3(0.35, 0.55, 0.9);
uniform float band_energy = 0.6;
uniform float band_width = 0.05;
uniform vec3 cloud_color : source_color = vec3(0.08, 0.1, 0.18);
uniform float cloud_amount = 0.5;
uniform float star_amount = 0.6;
uniform vec3 moon_dir = vec3(0.0, 0.0, 0.0);   // zero = no moon
uniform vec3 moon_color : source_color = vec3(0.8, 0.9, 1.0);
uniform float moon_size = 0.03;
uniform float moon_energy = 4.0;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float vnoise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { float a = 0.5; float s = 0.0; for (int i = 0; i < 5; i++) { s += a * vnoise(p); p *= 2.1; a *= 0.5; } return s; }

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 c = h > 0.0 ? mix(horizon_color, top_color, pow(clamp(h, 0.0, 1.0), 0.45)) : mix(horizon_color, bottom_color, pow(clamp(-h, 0.0, 1.0), 0.35));
	c += band_color * band_energy * exp(-abs(h) / band_width);
	float turn = radians(stage_sky_turn);
	vec3 cd = vec3(d.x * cos(turn) - d.z * sin(turn), d.y, d.x * sin(turn) + d.z * cos(turn));
	float cl = smoothstep(0.45, 0.85, fbm(cd * 3.0 + vec3(0.0, 2.0, 0.0)));
	c += cloud_color * cl * cloud_amount * smoothstep(-0.05, 0.25, h);
	if (!AT_CUBEMAP_PASS) {
		vec3 sp = floor(d * 380.0);
		float st = step(0.9975, hash(sp)) * star_amount * smoothstep(0.05, 0.4, h);
		c += vec3(st);
	}
	if (length(moon_dir) > 0.0) {
		float m = dot(d, normalize(moon_dir));
		c += moon_color * moon_energy * smoothstep(cos(moon_size), cos(moon_size * 0.92), m);
		c += moon_color * 0.25 * pow(max(m, 0.0), 60.0);
	}
	COLOR = c;
}
