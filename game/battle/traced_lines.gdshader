// The outline of a weapon in lines of light (TracedWeapons), drawn from the low end to the tip. Every line is a flat strip
// that turns to the camera: VERTEX is one end, CUSTOM0.xyz the other, CUSTOM0.w the side (-1 or 1).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

instance uniform float drawn = 0.0;    // 0 nothing, 1 to the tip
instance uniform float strength = 1.0;

uniform vec3 line_color : source_color = vec3(1.0);
uniform float energy = 1.0;
uniform float width = 0.004; // metres
uniform float low_end = 0.0;
uniform float high_end = 1.0;

varying float along;
varying float across;

void vertex() {
	along = (VERTEX.y - low_end) / max(high_end - low_end, 0.001);
	vec3 here = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 there = (MODELVIEW_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz;
	vec3 way = there - here;
	vec3 side = cross(way, here);
	side = length(side) > 0.000001 ? normalize(side) : vec3(1.0, 0.0, 0.0);
	across = CUSTOM0.w;
	here += side * across * sign(NORMAL.x) * width; // NORMAL.x: which end this is; seen from the far end left and right swap
	here *= 0.998; // just in front of the metal
	POSITION = PROJECTION_MATRIX * vec4(here, 1.0);
}

void fragment() {
	if (along > drawn) {
		discard;
	}
	float core = 1.0 - abs(across);
	float head = smoothstep(0.12, 0.0, drawn - along) * step(drawn, 0.999); // the drawing end is the brightest
	ALBEDO = line_color * energy * (core * core + 2.0 * head * core) * strength;
}
