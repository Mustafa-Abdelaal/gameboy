shader_type spatial;
render_mode unshaded, fog_disabled, blend_mix, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled;
// Over the whole picture: what bursts out where two rocks touch. It reads how far each point of the picture is, so the dust stands behind
// the edge of the lower rock and in front of everything else, and the pale cracks lie on that rock and run down it towards us.

#include "drawn.gdshaderinc"

uniform sampler2D depth_picture : hint_depth_texture, filter_nearest;
uniform vec4 light_tone : source_color = vec4(0.66, 0.66, 0.65, 1.0);
uniform vec4 shade_tone : source_color = vec4(0.45, 0.45, 0.46, 1.0);
uniform vec4 crumb_tone : source_color = vec4(0.13, 0.13, 0.14, 1.0);
uniform float rock_radius = 60.0;
uniform float upper_radius = 85.0;
uniform float wide_from = 20.0;         // half its width in metres when it starts, and what it grows to
uniform float wide_to = 92.0;
uniform float high_from = 5.0;
uniform float high_to = 62.0;
uniform float front = 34.0;             // how far before the middle of the rocks the dust stands
instance uniform vec3 rock_at = vec3(0.0);        // both rocks' middles, seen from this node
instance uniform vec3 upper_at = vec3(0.0, 200.0, 0.0);
instance uniform float age = 0.0;       // seconds since the touch
instance uniform float cracks = 0.0;    // 0 to 1: how far they have run

varying flat vec3 lower_world;
varying flat vec3 upper_world;
varying flat vec3 foot;                 // the place in the picture (x, y) where the dust comes out, z = how far away

const float LINES[8] = float[8](-1.42, -0.98, -0.56, -0.20, 0.10, 0.52, 0.92, 1.36);
const float LATE[8] = float[8](0.30, 0.12, 0.34, 0.42, 0.0, 0.22, 0.08, 0.26);

void vertex() {
	lower_world = (MODEL_MATRIX * vec4(rock_at, 1.0)).xyz;
	upper_world = (MODEL_MATRIX * vec4(upper_at, 1.0)).xyz;
	vec3 out_at = lower_world + mat3(MODEL_MATRIX) * vec3(0.0, rock_radius * 0.86, front);
	vec4 seen = VIEW_MATRIX * vec4(out_at, 1.0);
	vec4 there = PROJECTION_MATRIX * seen;
	foot = vec3(there.xy / there.w, -seen.z);
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 screen = SCREEN_UV * 2.0 - 1.0;
	float depth = texture(depth_picture, SCREEN_UV).x;
	vec4 seen = INV_PROJECTION_MATRIX * vec4(screen, depth, 1.0);
	vec3 here = (INV_VIEW_MATRIX * vec4(seen.xyz / seen.w, 1.0)).xyz;
	vec3 out_ = here - lower_world;
	float to_lower = abs(length(out_) - rock_radius);
	float to_upper = abs(distance(here, upper_world) - upper_radius);
	float on_rock = step(to_lower, to_upper) * (1.0 - step(rock_radius * 1.15, length(out_)));

	// the dust, in metres from its foot
	vec2 metres = (screen - foot.xy) * foot.z * vec2(INV_PROJECTION_MATRIX[0][0], abs(INV_PROJECTION_MATRIX[1][1]));
	metres.y = -metres.y;        // the picture counts downward
	float grown = 1.0 - exp(-2.1 * age);
	vec2 size = vec2(mix(wide_from, wide_to, grown), mix(high_from, high_to, 1.0 - exp(-1.5 * age)));
	vec3 dust = d_crown(vec2(metres.x, metres.y + size.y * 0.12) / size, age, 3.0);

	// the cracks, told as on a globe: round = to the left or right, down = from the top of the rock
	vec3 way = normalize(out_ * mat3(MODEL_MATRIX));
	float round_ = atan(way.x, way.z);
	float down = acos(clamp(way.y, -1.0, 1.0));
	float line = 0.0;
	for (int i = 0; i < 8; i++) {
		float own = float(i) * 13.0;
		float reach = 0.35 + 1.45 * clamp((cracks - LATE[i]) / (1.0 - LATE[i]), 0.0, 1.0) * step(LATE[i], cracks) - 0.35 * (1.0 - step(LATE[i], cracks));
		float bend = (d_noise(vec2(down * 7.0, own)) - 0.5) * 0.16 + (d_noise(vec2(down * 26.0, own + 3.0)) - 0.5) * 0.05;
		float saw = 0.55 + 0.65 * d_points(down * 13.0 + own, own) + 0.25 * d_points(down * 41.0, own + 1.0);
		float thick = 0.046 * pow(clamp((reach - down) / 1.1, 0.0, 1.0), 0.8) * saw;
		float off = abs(round_ - LINES[i] - bend) * sin(down);
		line = max(line, step(off, thick) * step(down, reach));
		// it branches
		for (int b = 0; b < 2; b++) {
			float start = 0.45 + 0.28 * float(b) + 0.2 * d_hash(vec2(own, float(b)));
			float way_out = (float(b) - 0.5) * 2.0 * (0.55 + 0.4 * d_hash(vec2(own + 1.0, float(b))));
			float past = down - start;
			float tip = min(reach - start - 0.12, 0.55);
			float side = abs(round_ - LINES[i] - bend - way_out * past) * sin(down);
			line = max(line, step(0.0, past) * step(past, tip) * step(side, 0.026 * clamp((tip - past) / 0.5, 0.0, 1.0) * saw));
		}
	}
	float pale = step(0.42, d_noise(vec2(round_ * 9.0, down * 5.0)));
	vec3 crack_tone = mix(shade_tone.rgb, light_tone.rgb, pale);

	vec3 tone = mix(mix(shade_tone.rgb, light_tone.rgb, dust.x), crumb_tone.rgb, dust.z);
	// crumbs thrown ahead of the dust
	vec2 fly = metres / (9.0 + 26.0 * grown);
	float loose = d_crumbs(fly * 3.4 + 40.0, 0.34) * step(length(metres / size), 1.75) * (1.0 - dust.y);
	ALBEDO = on_rock > 0.5 ? crack_tone : mix(tone, crumb_tone.rgb, loose);
	ALPHA = on_rock > 0.5 ? line * step(0.001, cracks) : max(dust.y, loose);
}
