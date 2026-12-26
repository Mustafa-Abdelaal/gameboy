shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never;
// Translucent shield bubble: faint body, bright rim, a glowing hexagon grid and a pulse
// that sweeps up the surface. `flash` lights it up on a hit.

uniform vec4 color : source_color = vec4(0.5, 0.8, 1.0, 1.0);
uniform float base_alpha = 0.2;
uniform float rim_alpha = 0.8;
uniform float flash = 0.0;
uniform float hex_scale = 4.5;
uniform float hex_alpha = 0.0;
uniform float wave_speed = 0.7;

varying vec3 local_pos;
varying vec3 local_normal;

// Distance to the nearest edge of a hexagon grid (0 on a line, up to about 0.5 in a cell center).
float hex_edge(vec2 p) {
	vec2 s = vec2(1.0, 1.7320508);
	vec2 a = mod(p, s) - s * 0.5;
	vec2 b = mod(p - s * 0.5, s) - s * 0.5;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	vec2 q = abs(g);
	return 0.5 - max(dot(q, s * 0.5), q.x);
}

void vertex() {
	local_pos = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.5);
	vec3 n = abs(normalize(local_normal));
	n = pow(n, vec3(4.0));
	n /= max(n.x + n.y + n.z, 0.0001);
	vec3 p = local_pos * hex_scale;
	float e = n.x * hex_edge(p.yz) + n.y * hex_edge(p.xz) + n.z * hex_edge(p.xy);
	float lines = (1.0 - smoothstep(0.0, 0.07, e)) * hex_alpha;
	float wave_pos = fract(TIME * wave_speed);
	float h = local_pos.y / max(length(local_pos), 0.001) * 0.5 + 0.5;
	float wave = exp(-pow((h - wave_pos) * 7.0, 2.0));
	float cells = (1.0 - smoothstep(0.0, 0.25, e)) * wave * hex_alpha * 1.4;
	ALBEDO = color.rgb * (1.0 + rim * 0.6 + wave * 0.4);
	ALPHA = clamp(base_alpha + rim * rim_alpha + flash + lines + cells, 0.0, 1.0);
}
