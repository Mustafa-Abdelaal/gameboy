shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// The light that follows the edge of Mash's shield when she sweeps it round: a thin crescent lying level round her, from behind her,
// past her right side, to the enemy in front (+Z of the scene is ahead). `progress` 0 to 1 is its whole life.
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec3 core : source_color = vec3(0.92, 0.97, 1.0);
uniform vec3 edge : source_color = vec3(0.45, 0.68, 1.0);
uniform float glow = 1.7;
uniform float arrives = 0.45;
uniform float from_turn = 0.12;
uniform float to_turn = 0.56;
uniform float tail = 0.34;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float out_from_her = length(p);
	// 0 behind her, a quarter to her right, a half ahead
	float turn = atan(-p.x, -p.y) / TAU;
	turn = turn < -0.25 ? turn + 1.0 : turn;
	float head = mix(from_turn, to_turn, clamp(progress / arrives, 0.0, 1.0));
	float behind = (head - turn) / tail;
	float along = step(0.0, behind) * step(behind, 1.0) * pow(1.0 - clamp(behind, 0.0, 1.0), 1.4);
	float width = mix(0.02, 0.2, 1.0 - clamp(behind, 0.0, 1.0));
	float inwards = (0.97 - out_from_her) / width;
	float body = step(0.0, inwards) * pow(1.0 - clamp(inwards, 0.0, 1.0), 1.6);
	float streaks = 0.75 + 0.25 * sin(out_from_her * 120.0);
	float fade = 1.0 - smoothstep(arrives, 1.0, progress);
	ALBEDO = mix(edge, core, body * body) * glow;
	ALPHA = clamp(body * along * streaks, 0.0, 1.0) * fade;
}
