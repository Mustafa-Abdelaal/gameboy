shader_type spatial;
// Small specks that float around a stage (embers, dust, grit): StageMotes, drawn by StageAmbienceView. Every speck is
// one square of a MultiMesh with eight random numbers; its place is worked out here from `clock`, so nothing is
// simulated and a camera cut never empties the picture.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "stage_ambience.gdshaderinc"

const float SMALLEST_PIXELS = 1.3;  // a speck smaller than this would flicker: it grows to it and fades instead

uniform vec2 radius = vec2(0.0, 1.0);
uniform vec2 height = vec2(0.0, 1.0);
uniform bool near_camera = false;
uniform vec3 near_box = vec3(1.0);
uniform vec2 near_fade = vec2(0.0, 1.0);
uniform float wind_speed = 0.0;
uniform vec2 wind_way = vec2(1.0, 0.0);
uniform float rise_speed = 0.0;
uniform float speed_spread = 0.0;
uniform float sway = 0.0;
uniform float sway_seconds = 1.0;
uniform vec2 size = vec2(0.01, 0.02);
uniform vec4 color : source_color = vec4(1.0);
uniform vec4 color_2 : source_color = vec4(1.0);
uniform float energy = 1.0;
uniform float glow = 1.0;
uniform float softness = 1.0;
uniform float stretch = 1.0;
uniform float twinkle = 0.0;
uniform float twinkle_seconds = 1.0;

varying vec4 look;

void vertex() {
	vec4 a = INSTANCE_CUSTOM;
	vec4 b = COLOR;
	float pace = 1.0 + speed_spread * (b.y * 2.0 - 1.0);
	float show = 1.0;
	vec3 at;
	vec3 flight;
	if (near_camera) {
		flight = vec3(wind_way.x * wind_speed, rise_speed, wind_way.y * wind_speed) * pace;
		vec3 from_camera = mod(a.xyz * near_box + flight * clock - CAMERA_POSITION_WORLD, near_box) - near_box * 0.5;
		vec3 edge = 1.0 - smoothstep(vec3(0.35), vec3(0.5), abs(from_camera) / near_box);
		show = edge.x * edge.y * edge.z;
		at = CAMERA_POSITION_WORLD + from_camera;
	} else {
		float out_there = sqrt(mix(radius.x * radius.x, radius.y * radius.y, a.y));
		float turn = a.x * TAU + wind_speed * pace * clock / out_there;
		float up = fract(a.z + rise_speed * pace * clock / (height.y - height.x));
		show = smoothstep(0.0, 0.15, up) * (1.0 - smoothstep(0.8, 1.0, up));
		at = vec3(cos(turn) * out_there, mix(height.x, height.y, up), sin(turn) * out_there);
		flight = vec3(-sin(turn) * wind_speed, rise_speed, cos(turn) * wind_speed);
	}
	float beat = TAU * (clock / sway_seconds * pace + a.w);
	at += sway * vec3(sin(beat), 0.5 * sin(beat * 0.7 + b.z * TAU), cos(beat * 0.83)) * 0.7;
	show *= 1.0 - twinkle * (0.5 + 0.5 * sin(TAU * (clock / twinkle_seconds * (0.7 + 0.6 * b.z) + b.w)));

	vec3 seen = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	float away = max(-seen.z, 0.001);
	show *= smoothstep(near_fade.x, near_fade.y, away);
	float wide = mix(size.x, size.y, b.x * b.x * b.x);
	float pixels = wide * PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y * 0.5 / away;
	float grow = max(1.0, SMALLEST_PIXELS / pixels);
	wide *= grow;
	show /= grow * grow;

	vec2 along = (VIEW_MATRIX * vec4(flight, 0.0)).xy;
	along = stretch > 1.0 && length(along) > 0.001 ? normalize(along) : vec2(1.0, 0.0);
	seen.xy += (along * VERTEX.x * stretch + vec2(-along.y, along.x) * VERTEX.y) * wide * 0.5;
	look = mix(color, color_2, b.w);
	look.a *= show * level;
	VERTEX = seen;
	NORMAL = vec3(0.0, 0.0, 1.0);
	POSITION = behind_the_fight(PROJECTION_MATRIX * vec4(seen, 1.0), seen, VIEW_MATRIX, PROJECTION_MATRIX);
}

void fragment() {
	float cover = look.a * (1.0 - smoothstep(1.0 - softness, 1.0, length(UV * 2.0 - 1.0)));
	ALBEDO = look.rgb * energy * cover;
	ALPHA = cover * (1.0 - glow);
}
