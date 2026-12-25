// Shared by the things that float around a stage (motes, light shafts): they are never drawn over the fight.
uniform float level = 1.0;        // 0 = hidden (the arena is dark), 1 = shown in full
uniform float clock = 0.0;        // game seconds since the stage was built
uniform float clear_reach = 0.0;  // how far from the arena centre the fight can reach, meters

// The depth a point is tested with: its own, but never nearer than the far side of the fight. So a fighter, or the
// floor under one, always hides it, even when it floats between the camera and the fighter.
vec4 behind_the_fight(vec4 clip, vec3 at_view, mat4 view, mat4 projection) {
	float far_side = -(view * vec4(0.0, 0.0, 0.0, 1.0)).z + clear_reach;
	vec4 there = projection * vec4(0.0, 0.0, min(at_view.z, -max(far_side, clear_reach)), 1.0);
	return vec4(clip.xy, there.z / there.w * clip.w, clip.w);
}
