shader_type spatial;
// The dark round Mash while Lord Camelot is called: black, with a blue lift over the horizon, a few stars and, for the shout, speed lines.
render_mode unshaded, cull_front, shadows_disabled, fog_disabled, depth_draw_opaque;

uniform float lift = 0.0;     // how much dark blue stands in the sky
uniform float violet = 0.0;   // 1 = that blue has turned violet
uniform float streaks = 0.0;  // speed lines, 0 to 1

varying vec3 way;

void vertex() {
	way = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec3 d = normalize(way);
	float up = smoothstep(-0.05, 0.75, d.y);
	vec3 colour = mix(vec3(0.004, 0.022, 0.085), vec3(0.035, 0.012, 0.09), violet) * lift * mix(0.45, 1.0, up) * 2.0;
	vec2 cell = floor(d.xy * 90.0 + d.zz * 37.0);
	colour += vec3(0.4, 0.6, 1.0) * step(0.996, hash(cell)) * lift * 0.25 * up;
	if (streaks > 0.0) {
		float turn = atan(d.x, d.z);
		float row = floor(d.y * 150.0);
		float pace = 1.6 + 2.6 * hash(vec2(row, 3.0));
		float along = turn * 1.3 - TIME * pace + hash(vec2(row, 9.0)) * 20.0;
		float bit = hash(vec2(row, floor(along)));
		float line = smoothstep(0.62, 1.0, bit) * smoothstep(0.0, 0.35, fract(along)) * smoothstep(1.0, 0.55, fract(along));
		line *= smoothstep(0.5, 0.15, abs(fract(d.y * 150.0) - 0.5));
		colour = mix(colour, vec3(0.012, 0.008, 0.04) + vec3(0.30, 0.26, 0.75) * line, streaks);
	}
	ALBEDO = colour;
}
