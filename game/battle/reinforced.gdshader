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
// Bright lines that climb the length and step aside now and then, like a circuit. 0 = none.
uniform vec3 line_color : source_color = vec3(1.0);
uniform float lines = 0.0;
uniform float line_half = 0.004; // metres
uniform float line_step = 0.2; // metres of length from one step aside to the next
const float LANES = 3.0;

varying float up;
varying vec3 at;

void vertex() {
	up = (VERTEX.y - bottom) / length_up;
	at = VERTEX;
}

// How much of a line is here, 0 to 1. The lines run along the weapon, each LANES-th of the way round it.
float circuit() {
	float round_it = atan(at.x, at.z) / TAU * LANES;
	float lane = TAU * length(at.xz) / LANES;
	float run = at.y / line_step;
	float odd = mod(floor(run), 2.0);
	// a step aside at 45 degrees: as far round as along
	float aside = clamp((fract(run) - 0.5) * line_step / (lane * 0.5) + 0.5, 0.0, 1.0) * 0.5;
	float from_line = abs(fract(round_it + mix(aside, 0.5 - aside, odd)) - 0.5) * lane;
	float soft = fwidth(at.y) * 0.75;
	return 1.0 - smoothstep(line_half, line_half + max(soft, 0.001), from_line);
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	float lit = 1.0 - smoothstep(drawn * 1.15 - 0.15, drawn * 1.15, up);
	ALBEDO = glow_color * (body_share + rim) * level * lit;
	if (lines > 0.0) {
		ALBEDO += line_color * circuit() * lines * level * lit;
	}
}
