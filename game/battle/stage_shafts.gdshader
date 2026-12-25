shader_type spatial;
// Light shafts around a stage (StageShafts, drawn by StageAmbienceView): each is one long square that leans toward the
// light and turns round its own length to face the camera, soft on every side.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "stage_ambience.gdshaderinc"

uniform vec3 to_light = vec3(0.0, 1.0, 0.0);
uniform float beam_length = 1.0;
uniform vec4 color : source_color = vec4(1.0);
uniform float strength = 0.0;
uniform float breathe = 0.0;
uniform float breathe_seconds = 1.0;
uniform float streaks = 0.0;
uniform vec2 near_fade = vec2(0.0, 1.0);

varying float bright;
varying float own;

void vertex() {
	vec4 spot = INSTANCE_CUSTOM;  // x, z, width, a random number
	vec3 foot = vec3(spot.x, 0.0, spot.y);
	vec3 to_camera = normalize(CAMERA_POSITION_WORLD - foot);
	vec3 side = cross(to_light, to_camera);
	float broadside = length(side);
	vec3 at = foot + to_light * beam_length * (VERTEX.y * 0.5 + 0.5) + side / max(broadside, 0.001) * VERTEX.x * spot.z * 0.5;
	vec3 seen = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	bright = strength * level * smoothstep(0.1, 0.5, broadside);  // looked at along its length it would be a wall of light
	bright *= 1.0 - breathe * (0.5 + 0.5 * sin(TAU * (clock / breathe_seconds + spot.w)));
	own = spot.w * TAU;
	VERTEX = seen;
	NORMAL = vec3(0.0, 0.0, 1.0);
	POSITION = behind_the_fight(PROJECTION_MATRIX * vec4(seen, 1.0), seen, VIEW_MATRIX, PROJECTION_MATRIX);
}

void fragment() {
	float across = UV.x * 2.0 - 1.0;
	float up = 1.0 - UV.y;
	float soft = 1.0 - smoothstep(0.0, 1.0, abs(across));
	soft *= smoothstep(0.0, 0.3, up) * (1.0 - smoothstep(0.35, 1.0, up));
	float lines = sin(across * 9.0 + own + clock * 0.11) * sin(across * 5.0 - own * 2.0 - clock * 0.07);
	soft *= 1.0 + streaks * lines;
	soft *= smoothstep(near_fade.x, near_fade.y, -VERTEX.z);
	ALBEDO = color.rgb * soft * bright;
	ALPHA = 0.0;  // light only adds
}
