shader_type spatial;
// The cut a blade of Madara's Susanoo leaves in the air where it goes through the enemy: a thin white-hot line, a short
// star in its middle and a soft blue glow round it. A flat sheet that turns to the camera; `roll` is the way of the cut.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, ambient_light_disabled, blend_premul_alpha;

// seconds since the blow (moved by the scene's own AnimationPlayer)
instance uniform float age = -1.0;
uniform float roll = 0.0;  // degrees, 0 = level, 90 = upright
uniform vec2 size = vec2(12.0, 12.0);  // metres of the sheet
uniform float reach = 5.0;  // half of the line, metres
uniform float thick = 0.10;
uniform float line_life = 0.30;
uniform float star_life = 0.12;
uniform float glow_life = 0.34;
uniform float glow_wide = 1.5;
uniform vec3 hot_color = vec3(3.0, 5.0, 6.0);
uniform vec3 blue_color = vec3(0.05, 0.75, 3.2);
uniform vec3 deep_color = vec3(0.01, 0.05, 0.9);

void vertex() {
	mat4 facing = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * facing;
}

void fragment() {
	if (age < 0.0) {
		discard;
	}
	vec2 p = (UV - 0.5) * size * vec2(1.0, -1.0);
	float a = radians(roll);
	p = vec2(p.x * cos(a) + p.y * sin(a), p.y * cos(a) - p.x * sin(a));
	float left = clamp(1.0 - age / line_life, 0.0, 1.0);
	float open = reach * (0.55 + 0.45 * (1.0 - exp(-age * 40.0)));
	float along = clamp(1.0 - abs(p.x) / open, 0.0, 1.0);
	float wide = max(thick * pow(along, 0.6) * left, 1e-4);
	float core = 1.0 - smoothstep(wide * 0.45, wide, abs(p.y));
	core *= step(0.001, along) * step(0.001, left);
	float rim = exp(-abs(p.y) / (thick * 2.4)) * along * left;
	float star = max(0.0, 1.0 - age / star_life);
	vec2 q = abs(vec2(p.x + p.y, p.x - p.y)) * 0.7071;
	float spikes = exp(-min(q.x, q.y) * 9.0) * exp(-max(q.x, q.y) * 1.5) + exp(-dot(p, p) * 2.2) * 0.9;
	spikes *= star * star;
	float glow_left = clamp(1.0 - age / glow_life, 0.0, 1.0);
	float glow = exp(-dot(p * vec2(0.42, 1.0), p * vec2(0.42, 1.0)) / (glow_wide * glow_wide)) * glow_left * glow_left;
	vec3 light = hot_color * (core + spikes) + blue_color * rim * 0.9 + mix(deep_color, blue_color, glow_left * 0.5) * glow * 0.55;
	ALBEDO = light;
	ALPHA = clamp(core + spikes + rim * 0.6 + glow * 0.45, 0.0, 1.0);
}
