shader_type sky;
// A painted sky: a picture of the upper half (left to right all the way round, bottom = horizon), one flat colour below.
// No TIME: the light it gives is worked out once. The clouds pass through a global parameter, which leaves that light alone.
uniform sampler2D picture : source_color, repeat_enable, filter_linear;
uniform vec3 below_color : source_color = vec3(0.6, 0.5, 0.46);
uniform float turn_degrees = 0.0;
uniform float energy = 1.0;
global uniform float stage_sky_turn;  // degrees the clouds have passed (StageAmbienceView); 0 = still

void sky() {
	float up = asin(clamp(EYEDIR.y, -1.0, 1.0)) / (0.5 * PI);
	float around = atan(EYEDIR.x, -EYEDIR.z) / TAU + 0.5 + (turn_degrees + stage_sky_turn) / 360.0;
	vec3 c = textureLod(picture, vec2(around, clamp(1.0 - up, 0.002, 0.998)), 0.0).rgb;
	COLOR = mix(below_color, c, smoothstep(-0.02, 0.01, up)) * energy;
}
