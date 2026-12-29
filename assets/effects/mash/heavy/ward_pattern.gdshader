shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// The thin sign of light on the round middle of Mash's shield: a ring, two six-sided lines and six short rays.
// `progress` 0 to 1 is its whole life: drawn round once, breathing, bright for a moment at `pulse_at`, then gone.
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float pulse_at : hint_range(0.0, 1.0) = 0.6;
uniform vec3 core : source_color = vec3(0.95, 0.97, 1.0);
uniform vec3 edge : source_color = vec3(0.62, 0.5, 1.0);
uniform float glow = 1.5;
uniform float line = 0.011;

float hexagon(vec2 p, float r) {
	vec2 q = abs(p);
	return max(q.x, q.x * 0.5 + q.y * 0.8660254) - r;
}

float stroke(float away, float wide) {
	float soft = max(fwidth(away), 0.0001);
	return 1.0 - smoothstep(wide, wide + soft * 1.5, abs(away));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float far = length(p);
	float turn = atan(p.x, -p.y) / TAU + 0.5;
	float drawn = smoothstep(turn - 0.03, turn + 0.03, progress / (pulse_at * 0.45) * 1.06 - 0.03);
	float ring = stroke(far - 0.88, line);
	float outer = stroke(hexagon(p, 0.7), line);
	float inner = stroke(hexagon(p.yx, 0.42), line * 0.8);
	float sixth = mod(turn * 6.0, 1.0) - 0.5;
	float rays = stroke(sixth * far, line * 0.7) * step(0.5, far) * step(far, 0.8);
	float lines = max(max(ring, outer), max(inner, rays * 0.7));
	float halo = exp(-abs(far - 0.88) * 24.0) * 0.25 + exp(-abs(hexagon(p, 0.7)) * 24.0) * 0.2;
	float pulse = smoothstep(pulse_at - 0.05, pulse_at, progress) * (1.0 - smoothstep(pulse_at, pulse_at + 0.22, progress));
	float gone = 1.0 - smoothstep(pulse_at + 0.12, 0.98, progress);
	float rim = 1.0 - smoothstep(0.92, 1.0, far);
	ALBEDO = mix(edge, core, clamp(lines * 0.55 + pulse * 0.5, 0.0, 1.0)) * glow * (1.0 + pulse);
	ALPHA = clamp(lines * (0.7 + pulse) + halo * (0.6 + pulse), 0.0, 1.0) * drawn * gone * rim;
}
