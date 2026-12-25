shader_type canvas_item;
render_mode unshaded;
// A picture of the screen as a pane of glass: cracks run out from the impact, then every piece falls
// on its own. The mesh comes from glass_shatter.gd: each piece is a fan of triangles round its middle.
//   VERTEX  the corner's place on the screen, in pixels
//   UV      the middle of the piece, in pixels
//   COLOR   rgb = three random numbers of the piece, a = 1 in its middle and 0 on its rim

uniform sampler2D picture : filter_linear, repeat_disable;
uniform vec2 area = vec2(1920.0, 1080.0);
uniform vec2 impact = vec2(960.0, 540.0);
uniform float crack = 0.0;   // how far the cracks have run: 0 = whole, 1 = everywhere
uniform float fall = 0.0;    // seconds since the glass let go
uniform float fall_seconds = 1.0;
uniform float stagger = 0.3;
uniform float burst = 600.0;
uniform float gravity = 2400.0;
uniform float turns = 0.5;
uniform float depth = 900.0;
uniform vec4 edge_color : source_color = vec4(1.0);
uniform float edge_width = 1.6;
uniform vec4 shine_color : source_color = vec4(1.0);

const float EYE = 1700.0;  // distance of the viewer's eye from the glass, in pixels

varying vec2 shot;
varying float rim;
varying float reach;
varying float lit;
varying float shine;
varying float strength;

void vertex() {
	vec2 mid = UV;
	vec3 dice = COLOR.rgb;
	float across = length(max(impact, area - impact));
	rim = COLOR.a;
	shot = VERTEX / area;
	reach = length(VERTEX - impact) / across;

	vec2 out_of = mid - impact;
	float far = length(out_of) / across;
	float t = max(fall - stagger * (far * 0.75 + dice.x * 0.25), 0.0);

	// Turn the piece round its own axis, in 3D.
	vec3 axis = normalize(vec3(dice.y - 0.5, dice.z - 0.5, (dice.x - 0.5) * 0.5) + vec3(0.001, 0.002, 0.0));
	float angle = TAU * turns * (0.5 + dice.z) * t * (1.0 + t);
	vec3 p = vec3(VERTEX - mid, 0.0);
	float c = cos(angle);
	float s = sin(angle);
	p = p * c + cross(axis, p) * s + axis * dot(axis, p) * (1.0 - c);
	vec3 n = vec3(0.0, 0.0, 1.0);
	n = n * c + cross(axis, n) * s + axis * dot(axis, n) * (1.0 - c);

	// Push it away from the blow, let it drop, and bring some pieces towards the viewer.
	vec2 way = out_of / max(length(out_of), 1.0);
	vec2 at = mid + way * burst * (0.4 + dice.y) * (1.0 - far * 0.5) * t;
	at.y += (gravity * t - burst * 0.35 * dice.z) * t;
	float z = p.z + depth * (dice.y - 0.3) * t;
	float size = EYE / max(EYE - z, EYE * 0.2);
	vec2 centre = area * 0.5;
	VERTEX = centre + (at + p.xy - centre) * size;

	lit = mix(0.45, 1.0, abs(n.z));
	float turned = min(t * 6.0, 1.0);
	shine = pow(abs(dot(n, normalize(vec3(0.45, -0.5, 0.74)))), 14.0) * turned;
	strength = 1.0 - smoothstep(fall_seconds * 0.72, fall_seconds, fall);
}

void fragment() {
	vec3 pic = texture(picture, shot).rgb;
	float px = rim / max(fwidth(rim), 0.00001);  // pixels to the rim of the piece
	float cracked = smoothstep(0.0, 0.05, crack * 1.06 - reach);
	float line = (1.0 - smoothstep(edge_width * 0.5, edge_width + 0.8, px)) * cracked;
	float glow = exp(-px / (edge_width * 5.0)) * 0.3 * cracked;
	vec3 col = pic * lit + shine_color.rgb * shine * shine_color.a;
	col = mix(col, edge_color.rgb, line * edge_color.a);
	col += edge_color.rgb * glow * edge_color.a;
	COLOR = vec4(col, strength);
}
