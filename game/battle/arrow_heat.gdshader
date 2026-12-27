shader_type spatial;
// Laid over an arrow or blade that is one metre long along Y: it glows from inside, with bright lines winding round it.
// `heat` 0 = nothing, `cooled` moves from the first colour to the second (Archer's arrow: red, then blue-white).
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform float heat = 0.0;
uniform float cooled = 0.0;
uniform float seconds = 0.0;
uniform vec3 color_hot : source_color = vec3(1.0, 0.08, 0.12);
uniform vec3 color_cool : source_color = vec3(0.2, 0.6, 1.0);
uniform vec3 color_line : source_color = vec3(1.0, 0.75, 0.75);
uniform float energy = 1.6;
uniform float line_energy = 3.0;
uniform float windings = 5.0;  // per metre
uniform float speed = 2.0;     // windings per second

varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float ang = atan(at.z, at.x) / TAU;
	float wave = abs(fract(at.y * windings + ang - seconds * speed) - 0.5) * 2.0;
	float line = smoothstep(0.78, 0.97, wave);
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.5);
	vec3 col = mix(color_hot, color_cool, cooled);
	ALBEDO = (col * energy * (0.45 + rim) + color_line * mix(vec3(1.0), col, 0.4) * line * line_energy) * heat;
}
