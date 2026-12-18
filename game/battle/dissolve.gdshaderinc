// A defeated enemy's body breaks up in noise with a glowing edge. Shared by every shader a fighter
// wears, so the body, its weapons and the ink outline lose the same pixels. `dissolve` is per mesh
// (0 solid .. 1 gone); instance_index keeps it on one slot across a material and its outline pass.
// The colour and sizes come from battle_presentation.tres through Dissolve (game/battle/dissolve.gd).
// The shader's vertex() writes v_dissolve_pos (world space: a dead body holds its last pose).

instance uniform float dissolve : instance_index(5) = 0.0;
uniform vec4 dissolve_edge_color : source_color = vec4(1.0);
uniform float dissolve_edge_width = 0.1;   // share of the noise range that glows ahead of the hole
uniform float dissolve_cell = 0.1;         // metres, the size of one noise blob

varying vec3 v_dissolve_pos;


float dissolve_hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.11, 0.17, 0.23));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}


// Value noise in 0..1.
float dissolve_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(dissolve_hash(i), dissolve_hash(i + vec3(1.0, 0.0, 0.0)), f.x),
			mix(dissolve_hash(i + vec3(0.0, 1.0, 0.0)), dissolve_hash(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(dissolve_hash(i + vec3(0.0, 0.0, 1.0)), dissolve_hash(i + vec3(1.0, 0.0, 1.0)), f.x),
			mix(dissolve_hash(i + vec3(0.0, 1.0, 1.0)), dissolve_hash(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}


// How far this pixel is ahead of the hole: below 0 it is gone, below the edge width it glows.
float dissolve_margin() {
	return dissolve_noise(v_dissolve_pos / max(dissolve_cell, 0.001)) - (dissolve * (1.0 + dissolve_edge_width) - dissolve_edge_width);
}
