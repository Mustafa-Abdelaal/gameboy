shader_type spatial;
// The light a falling blade leaves behind. The mesh is the surface the blade really sweeps in the clip "four_blades"
// (make_four_blades.py): UV.x = the second of the clip the blade was there, UV.y = along the blade, 0 near the fist, 1 the tip.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled, blend_mix;

// the second of the clip that is showing
instance uniform float moment = -10.0;
uniform vec3 edge_color = vec3(0.24, 1.75, 3.1);
uniform vec3 body_color = vec3(0.01, 0.16, 2.3);
uniform vec3 old_color = vec3(0.02, 0.0, 1.2);
// seconds a stretch of the trail lives, and how much of it is the bright front
uniform float life = 0.20;
uniform float bright = 0.014;
// it is nothing this near to the camera and whole from there on (metres): a camera may stand in its way
uniform vec2 lens_free = vec2(6.0, 12.0);
uniform float strength : hint_range(0.0, 1.0) = 0.62;

float hash1(float n) {
	return fract(sin(n * 91.7) * 4375.5);
}

float streaks(float y) {
	float i = floor(y);
	return mix(hash1(i), hash1(i + 1.0), smoothstep(0.0, 1.0, fract(y)));
}

void fragment() {
	float age = moment - UV.x;
	if (age < 0.0 || age > life) {
		discard;
	}
	float gone = age / life;
	// threads along the way of the cut: the thin ones go out first
	float thread = streaks(UV.y * 13.0) * 0.55 + streaks(UV.y * 47.0 + 7.0) * 0.45;
	float reach = smoothstep(0.0, 0.75, UV.y) * (1.0 - smoothstep(0.985, 1.0, UV.y));
	float tipward = smoothstep(0.86, 0.985, UV.y);
	float body = smoothstep(gone * 0.95 - 0.10, gone * 0.95 + 0.30, thread * 0.85 + tipward * 0.45);
	float front = exp(-age / bright);
	// blue and see-through; only the line right behind the blade and the way of the tip are pale
	float pale = max(front, tipward * (1.0 - gone) * (0.25 + 0.4 * thread));
	ALBEDO = mix(mix(body_color, old_color, smoothstep(0.1, 0.8, gone)), edge_color, pale);
	ALPHA = reach * body * (1.0 - gone) * mix(strength * (0.45 + 0.55 * thread), 0.95, pale) * smoothstep(lens_free.x, lens_free.y, length(VERTEX));
}
