shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
// The thin light on a weapon its fighter has reinforced: along its outline, and climbing from the grip when it starts.
// A second pass over the weapon's own material (ChangedBody), so the metal under it stays metal.

uniform vec3 glow_color : source_color = vec3(0.45, 0.9, 0.76);
uniform float rim_power = 2.5;
uniform float body_share = 0.1;
uniform float level = 0.0;
uniform float drawn = 1.0; // how much of the length is lit, from the bottom up
uniform float bottom = 0.0;
uniform float length_up = 1.0;

varying float up;

void vertex() {
	up = (VERTEX.y - bottom) / length_up;
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	float lit = 1.0 - smoothstep(drawn * 1.15 - 0.15, drawn * 1.15, up);
	ALBEDO = glow_color * (body_share + rim) * level * lit;
}
