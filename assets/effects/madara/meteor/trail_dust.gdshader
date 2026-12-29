shader_type spatial;
render_mode unshaded, fog_disabled, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Dust that comes off the meteor and is left behind by it, for ever anew. Squares that face the camera; UV2 = own numbers.
#include "noise.gdshaderinc"

uniform vec3 pale : source_color = vec3(0.60, 0.61, 0.60);
uniform vec3 shade : source_color = vec3(0.40, 0.42, 0.42);
uniform float life = 3.4;
uniform sampler2D depth : hint_depth_texture, repeat_disable, filter_nearest;
instance uniform vec3 stream = vec3(0.0, 0.2, 0.0);
instance uniform float amount = 1.0;

varying float own;
varying float age;
varying float wide;
varying float away;

void vertex() {
	own = UV2.y;
	float clock = TIME / life + own;
	age = fract(clock);
	float round_no = floor(clock);
	float turn = (UV2.x + round_no * 0.618) * TAU;
	float up = mix(-0.80, 0.95, fract(own * 7.31 + round_no * 0.37)) * (stream.y >= 0.0 ? 1.0 : -1.0);
	vec3 out_ = vec3(cos(turn) * sqrt(1.0 - up * up), up, sin(turn) * sqrt(1.0 - up * up));
	vec3 middle = out_ * (0.96 + 0.16 * age) + stream * life * age * mix(0.6, 1.2, fract(own * 3.7));
	// it slides round the rock instead of through it
	middle *= max(1.0, 0.98 / max(length(middle), 0.01));
	float size = mix(0.14, 0.34, fract(own * 11.7)) * mix(0.35, 1.5, sqrt(age)) * length(MODEL_MATRIX[0].xyz);
	vec3 at = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz)) * middle * length(MODEL_MATRIX[0].xyz) + MODEL_MATRIX[3].xyz;
	at += (INV_VIEW_MATRIX[0].xyz * (UV.x * 2.0 - 1.0) + INV_VIEW_MATRIX[1].xyz * (UV.y * 2.0 - 1.0)) * size;
	wide = size;
	away = -(VIEW_MATRIX * vec4(at, 1.0)).z;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	vec3 roll = vec3(own * 37.0, own * 91.0, TIME * 0.25);
	float bumps = fbm(vec3(at * 2.2, 0.0) + roll, 5);
	float body = 1.0 - length(at) + (bumps - 0.5) * 1.2 - 0.30;
	float lit = at.y * 0.4 + (fbm(vec3(at * 2.8 + 0.2, 0.0) + roll + 5.0, 4) - 0.5) * 2.4;
	ALBEDO = mix(shade, pale, smoothstep(-0.5, 0.5, lit));
	// soft where it touches the rock, and gone right in front of the camera
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth, SCREEN_UV).r, 1.0);
	float touch = clamp((-behind.z / behind.w - away) / (wide * 0.8), 0.0, 1.0) * smoothstep(0.5, 2.0, away / wide);
	ALPHA = touch * smoothstep(0.0, 0.95, body) * smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.45, 1.0, age)) * 0.50 * amount;
}
