shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Ribbons of ink and light, and scraps of paper, that lift off the pages and wind up into the seal above the storybook
// (content/presentation/stage_sets/storybook.tscn, "Streams"). Everything is worked out here from what each vertex
// carries (tools/fx/make_storybook_meshes.gd):
//   VERTEX  = a ribbon: how far along it (0 to 1), its side (-1 or 1), 0. A scrap: its corner in x and y, 1
//   CUSTOM0 = where it leaves the page (turn in radians, metres from the middle), a number of its own, its width in metres
// Colours are linear.

instance uniform float flow : instance_index(0) = 0.0;    // 0 nothing, 1 all of them
instance uniform float gone : instance_index(1) = 0.0;    // 0 there, 1 all drawn up into the seal

uniform vec3 colours[4];
uniform float top = 9.0;                // metres: where the seal is
uniform float top_radius = 3.2;
uniform float winds = 0.42;             // turns round the middle on the way up
uniform float speed = 0.55;             // ways up a second
uniform float long_part = 0.42;         // the part of a ribbon that is seen at a time
uniform float climbs = 1.9;             // above 1: flat over the page first, then steep

varying flat vec3 paint;
varying float along;
varying flat float head;
varying flat float kind;

vec3 way_up(float s, vec4 start) {
	float out_there = mix(start.y, top_radius * (0.35 + 0.65 * start.z), smoothstep(0.0, 1.0, s));
	float turn = start.x + (s * s * winds + 0.04 * sin(s * 9.0 + start.z * 30.0)) * TAU;
	return vec3(sin(turn) * out_there, 0.1 + top * pow(s, climbs), cos(turn) * out_there);
}

void vertex() {
	vec4 start = CUSTOM0;
	kind = VERTEX.z;
	float beat = TIME * speed * (0.75 + 0.5 * start.z) + start.z * 17.0;
	head = fract(beat) * (1.0 + long_part);
	paint = colours[int(fract(start.z * 7.7) * 3.99)];
	float there = step(start.z, flow);
	vec3 v;
	if (kind < 0.5) {
		along = VERTEX.x;
		vec3 here = way_up(along, start);
		vec3 on = normalize(way_up(along + 0.01, start) - here);
		vec3 across = normalize(cross(on, vec3(-here.x, 2.0, -here.z)));
		float thin = sin(clamp((along - head + long_part) / long_part, 0.0, 1.0) * PI);
		v = here + across * VERTEX.y * start.w * thin * there;
	} else {
		along = head / (1.0 + long_part);
		vec3 here = way_up(along, start);
		float a = TIME * (3.0 + start.z * 5.0) + start.z * 40.0;
		vec3 x = vec3(cos(a), sin(a * 0.7), sin(a));
		vec3 y = normalize(cross(x, vec3(0.3, 1.0, 0.2)));
		v = here + (normalize(x) * VERTEX.x + y * VERTEX.y) * start.w * there * smoothstep(0.0, 0.08, along) * (1.0 - smoothstep(0.85, 1.0, along));
	}
	VERTEX = v;
}

void fragment() {
	if (gone >= 1.0 || flow <= 0.0 || along < gone) {
		discard;
	}
	if (kind < 0.5 && (along > head || along < head - long_part)) {
		discard;
	}
	ALBEDO = paint * (kind < 0.5 ? 1.0 + 1.5 * smoothstep(head - 0.06, head, along) : 0.8);
}
