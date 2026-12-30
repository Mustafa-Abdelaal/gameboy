shader_type canvas_item;
// Laid over the finished picture in Jotaro's ultimate: the veil of the stopped world, the ring of bent air that runs out, the pale
// negative blink and the white in which time runs on. It sits on the picture and not in the 3D world, because the stopped world takes
// the colour out of everything in 3D.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform vec4 veil : source_color = vec4(0.72, 0.7, 1.0, 1.0);
uniform float veil_share = 0.0;
uniform float edge_dark = 0.0; // how much darker the corners are
uniform vec2 ring_at = vec2(0.5);
uniform float ring_radius = 0.0; // in picture heights
uniform float ring_width = 0.12;
uniform float ring_bend = 0.0; // how far the picture moves in the ring, in picture heights
uniform float negative = 0.0;
uniform float white = 0.0;

void fragment() {
	float wide = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 off = (SCREEN_UV - ring_at) * vec2(wide, 1.0);
	float away = max(length(off), 0.0001);
	float t = (away - ring_radius) / ring_width;
	float band = exp(-t * t);
	vec2 push = off / away / vec2(wide, 1.0) * band * ring_bend;
	vec3 seen;
	seen.r = textureLod(screen, SCREEN_UV - push * 1.12, 0.0).r;
	seen.g = textureLod(screen, SCREEN_UV - push, 0.0).g;
	seen.b = textureLod(screen, SCREEN_UV - push * 0.88, 0.0).b;
	seen += vec3(0.75, 0.72, 1.0) * band * ring_bend * 1.6;
	float luma = dot(seen, vec3(0.3, 0.59, 0.11));
	seen = mix(seen, seen * veil.rgb, veil_share);
	vec2 corner = SCREEN_UV - 0.5;
	seen *= 1.0 - edge_dark * smoothstep(0.12, 0.62, dot(corner, corner) * 1.6);
	seen = mix(seen, mix(vec3(0.62, 0.6, 0.78), vec3(1.0, 0.98, 0.95), pow(1.0 - clamp(luma, 0.0, 1.0), 2.2)), negative);
	seen = mix(seen, vec3(1.0, 0.99, 1.0), white);
	COLOR = vec4(seen, 1.0);
}
