shader_type spatial;
// Rocks as real shapes, all of one blow in one mesh drawn many times (MultiMesh). Each instance brings its way up and its size: they are
// thrown, turn, fall, lie for a moment and sink into the ground. With `pushed` = 1 they are slabs the blow presses up out of the ground.
render_mode cull_back, depth_draw_opaque, diffuse_toon, specular_disabled;
#include "res://assets/props/madara_susanoo/susanoo_common.gdshaderinc"

instance uniform float age = -1.0;
uniform float falls = 15.0;
uniform float sink_from = 0.9;  // seconds
uniform float sink_to = 1.3;
uniform float pushed = 0.0;
uniform vec3 top_color : source_color = vec3(0.50, 0.38, 0.27);
uniform vec3 side_color : source_color = vec3(0.33, 0.24, 0.17);
uniform vec3 deep_color : source_color = vec3(0.17, 0.12, 0.10);
varying vec3 place;
varying flat float shade;

mat3 turned(vec3 axis, float angle) {
	float s = sin(angle);
	float c = cos(angle);
	vec3 a = normalize(axis) * (1.0 - c);
	vec3 n = normalize(axis);
	return mat3(vec3(c + a.x * n.x, a.x * n.y + s * n.z, a.x * n.z - s * n.y), vec3(a.y * n.x - s * n.z, c + a.y * n.y, a.y * n.z + s * n.x),
			vec3(a.z * n.x + s * n.y, a.z * n.y - s * n.x, c + a.z * n.z));
}

void vertex() {
	vec3 speed = INSTANCE_CUSTOM.xyz;
	float r = INSTANCE_CUSTOM.w;
	vec3 own = vec3(r * 37.0, speed.x * 3.1 + 5.0, speed.z * 2.3 + float(INSTANCE_ID));
	float a = hash3(own);
	float b = hash3(own + 7.0);
	float c = hash3(own + 13.0);
	// a ball of few corners, each corner pulled in by its own amount: a broken stone
	vec3 corner = floor(VERTEX * 8.0 + 0.5);
	vec3 stone = VERTEX * mix(0.62, 1.12, hash3(corner + own)) * vec3(mix(0.8, 1.35, a), mix(0.6, 1.0, b), mix(0.75, 1.2, c));
	float t = max(age, 0.0);
	float sunk = smoothstep(sink_from + 0.25 * a, sink_to + 0.25 * a, age);
	vec3 at;
	if (pushed > 0.5) {
		float up = 1.0 - exp(-max(t - 0.05 * a, 0.0) * 22.0);
		vec3 axis = vec3(speed.z, 0.0, -speed.x) + vec3(0.001);
		stone = turned(axis, -(0.25 + 0.55 * b) * up) * (stone * vec3(1.0, 1.35, 1.0));
		at = vec3(0.0, mix(-1.3, 0.12, up), 0.0) * r;
	} else {
		float lands = (speed.y + sqrt(speed.y * speed.y + 0.6 * falls)) / falls;
		float fly = min(t, lands);
		at = speed * fly - vec3(0.0, 0.5 * falls * fly * fly, 0.0);
		stone = turned(vec3(a - 0.5, b - 0.5, c - 0.5) + vec3(0.01), c * 6.0 + (6.0 + 9.0 * b) * fly / (0.6 + r)) * stone;
	}
	at.y -= sunk * r * 2.4;
	// one that is still in the air shrinks to nothing, it can't sink
	VERTEX = (stone * r * (1.0 - sunk) * step(0.0, age)) + at;
	place = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	shade = a;
}

void fragment() {
	vec3 flat_way = normalize(cross(dFdy(place), dFdx(place)));
	flat_way *= sign(dot(flat_way, -normalize(place)));
	vec3 world_way = (INV_VIEW_MATRIX * vec4(flat_way, 0.0)).xyz;
	vec3 color = mix(deep_color, side_color, smoothstep(-0.65, 0.05, world_way.y + world_way.x * 0.45));
	color = mix(color, top_color, smoothstep(0.35, 0.60, world_way.y + world_way.x * 0.25));
	NORMAL = flat_way;
	ALBEDO = color * mix(0.75, 1.1, shade);
	EMISSION = ALBEDO * 0.10;
}
