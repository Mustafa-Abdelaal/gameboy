shader_type spatial;
// Behind the fireball: the whole picture filled with brown smoke torn outwards from the middle, orange near the fire,
// a dark ring of smoke that opens. Always as wide as the picture, a little behind the enemies.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float t = 0.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec2 middle = vec2(0.5, 0.68);
uniform vec3 smoke : source_color = vec3(0.58, 0.48, 0.4);
uniform vec3 dark : source_color = vec3(0.13, 0.08, 0.06);
uniform vec3 fire : source_color = vec3(1.0, 0.48, 0.08);
uniform vec3 blue : source_color = vec3(0.02, 0.62, 1.0);
varying vec2 at;

void vertex() {
	at = VERTEX.xy + 0.5;
	float away = -(VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).z + 9.0;
	vec4 there = PROJECTION_MATRIX * vec4(0.0, 0.0, -away, 1.0);
	POSITION = vec4(VERTEX.xy * 2.0 * there.w, there.z, there.w);
}

void fragment() {
	vec2 from = (at - middle) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0);
	float far = length(from);
	float turn = atan(from.y, from.x) / TAU;
	float torn = texture(noise, vec2(turn * 5.0, far * 0.25 - t * 0.9)).r * 0.6 + texture(noise, vec2(turn * 13.0, far * 0.4 - t * 1.4)).r * 0.4;
	// rays at the first moment, then rolling clouds of smoke
	float rolls = texture(noise, from * 0.8 - from * t * 0.16 + 0.3).r * 0.6 + texture(noise, from * 1.9 - from * t * 0.45).r * 0.4;
	torn = mix(torn, rolls, 0.75 * smoothstep(0.08, 0.35, t));
	vec3 color = mix(dark, smoke, smoothstep(0.42, 0.6, torn));
	float heat = exp(-far * 1.9) * smoothstep(0.0, 0.12, t);
	color += fire * smoothstep(0.45, 0.75, torn) * heat * 0.9;
	float ring = smoothstep(0.1, 0.35, t) * 1.0;
	color *= 1.0 - 0.7 * exp(-pow((far - ring) / 0.16, 2.0));
	// black smoke stands over the fire
	float plume = exp(-pow(from.x / (0.2 + 0.25 * torn - from.y * 0.12), 2.0)) * smoothstep(-0.12, -0.45, from.y) * smoothstep(0.2, 0.5, t);
	color *= 1.0 - 0.8 * plume * smoothstep(0.25, 0.5, torn + 0.1);
	// The blue light that shoots up out of the middle first, and dies as the fire takes over.
	float tower = exp(-pow(from.x / (0.13 + 0.12 * torn), 2.0)) * smoothstep(0.05, -0.1, from.y) * (0.5 + torn);
	color += blue * tower * smoothstep(0.02, 0.1, t) * (1.0 - smoothstep(0.2, 0.42, t)) * 2.0;
	ALBEDO = color;
	ALPHA = smoothstep(0.0, 0.05, t);
}
