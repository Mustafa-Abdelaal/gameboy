// Shared by the shaders of the things of prop cues (content/presentation/props/). An AnimationPlayer in the
// thing's scene moves these numbers on each mesh; the meshes come from tools/fx/make_prop_meshes.gd.
// The slots (instance_index) are written out because a mesh, its ink line and its other surfaces share them.

instance uniform float fade : instance_index(0) = 0.0;   // 0 there, 1 gone: set by PropPlayer
instance uniform float heat : instance_index(1) = 0.0;   // 0 cold, 1 white hot
instance uniform float hex : instance_index(2) = 0.0;    // 0 a round ring, 1 a six-sided frame
instance uniform float burst : instance_index(3) = 0.0;  // 0 whole, 1 the pieces are at their furthest
instance uniform float drift : instance_index(4) = 0.0;  // 0 pieces whole, 1 all of them shrunk to nothing

uniform float piece_reach = 1.0;      // how far a piece flies, as a share of its distance from the middle
uniform float piece_rise = 0.0;       // and up, while it drifts away
uniform float piece_turns = 0.6;      // turns of one piece during the burst
uniform float see_through = 1.0;      // 0: `fade` shrinks the pieces instead of taking pixels away

// A piece: COLOR.rgb is its middle (0.5 = 0), COLOR.a a number of its own between 0 and 1.
void break_apart(inout vec3 v, inout vec3 n, inout vec3 t, vec4 color) {
	vec3 middle = color.rgb * 2.0 - 1.0;
	vec3 axis = normalize(vec3(sin(color.a * 40.0), cos(color.a * 23.0), sin(color.a * 71.0) + 0.3));
	float angle = (burst + drift * 0.7) * piece_turns * TAU * (0.4 + color.a);
	float c = cos(angle);
	float s = sin(angle);
	mat3 turn = mat3(
		vec3(c + axis.x * axis.x * (1.0 - c), axis.y * axis.x * (1.0 - c) + axis.z * s, axis.z * axis.x * (1.0 - c) - axis.y * s),
		vec3(axis.x * axis.y * (1.0 - c) - axis.z * s, c + axis.y * axis.y * (1.0 - c), axis.z * axis.y * (1.0 - c) + axis.x * s),
		vec3(axis.x * axis.z * (1.0 - c) + axis.y * s, axis.y * axis.z * (1.0 - c) - axis.x * s, c + axis.z * axis.z * (1.0 - c)));
	float left = 1.0 - smoothstep(color.a * 0.5, color.a * 0.5 + 0.5, max(drift, fade * (1.0 - see_through)));
	v = middle * (1.0 + piece_reach * burst * (0.6 + 0.8 * color.a)) + turn * (v - middle) * left;
	v.y += piece_rise * drift * (0.4 + color.a);
	n = turn * n;
	t = turn * t;
}

// Round to six-sided. UV.x is the angle of the vertex's own segment, so both sides of a corner stay flat.
void bend_to_hex(inout vec3 v, inout vec3 n, inout vec3 t, vec2 uv) {
	float side = (floor(uv.x * 6.0) + 0.5) * PI / 3.0;
	vec2 to_side = vec2(cos(side), sin(side));
	vec2 out_dir = normalize(v.xz + vec2(1e-6, 0.0));
	v.xz *= mix(1.0, cos(PI / 6.0) / max(dot(out_dir, to_side), 0.5), hex);
	vec2 bent = normalize(mix(out_dir, to_side, hex));
	n.xz = bent * dot(n.xz, out_dir) + vec2(-bent.y, bent.x) * dot(n.xz, vec2(-out_dir.y, out_dir.x));
	t.xz = bent * dot(t.xz, out_dir) + vec2(-bent.y, bent.x) * dot(t.xz, vec2(-out_dir.y, out_dir.x));
}

void shape(inout vec3 v, inout vec3 n, inout vec3 t, vec2 uv, vec4 color) {
	if (hex > 0.0) {
		bend_to_hex(v, n, t, uv);
	}
	if (burst + drift + fade * (1.0 - see_through) > 0.0) {
		break_apart(v, n, t, color);
	}
}

// Fading takes pixels away in an even pattern (as in paper_prop.gdshader).
bool faded(vec2 pixel) {
	const float PATTERN[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	ivec2 cell = ivec2(pixel) % 4;
	return (PATTERN[cell.y * 4 + cell.x] + 0.5) / 16.0 < fade * see_through;
}

// A hard step with a clean edge, whatever the distance.
float cut(float at, float value) {
	float soft = max(fwidth(value), 1e-4);
	return smoothstep(at - soft, at + soft, value);
}
