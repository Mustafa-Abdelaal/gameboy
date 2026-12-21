shader_type spatial;
// Added light on a quad: 0 soft glow, 1 starburst of spikes, 2 shock ring, 3 lightning arcs,
// 4 glowing cracks, 5 tight corona hugging a sphere, 6 diagonal light streak across a sphere,
// 7 thin lensed arc above a sphere. Turned to the camera when `billboard` is on, else as the mesh lies.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform int kind = 0;
uniform bool billboard = true;
uniform vec4 color_a : source_color = vec4(1.0);
uniform vec4 color_b : source_color = vec4(0.5, 0.2, 1.0, 1.0);
uniform float intensity = 1.0;
uniform float falloff = 2.0;
uniform float width = 0.08;
uniform float detail = 12.0;
uniform float speed = 1.0;
uniform float roll_speed = 0.0;
// How much of the toward-camera push a glow gets, so floors and bodies do not slice it.
uniform float view_push = 0.0;
// Kind 2 ring shape: radius, uneven wobble, and breaks around it (0 keeps the clean ring).
uniform float ring_radius = 0.86;
uniform float ring_wobble = 0.0;
uniform float ring_break = 0.0;
// Kind 5 corona: how fast it falls away from the sphere edge.
// Kind 6 streak: angle (degrees, positive turns clockwise on screen), bow, crossing radius and width.
uniform float streak_angle = 35.0;
uniform float streak_curve = 0.0;
uniform float streak_rim = 0.72;
uniform float streak_rim_width = 0.1;
uniform float streak_wobble = 0.0;
// Kind 7 arc: radius, squash, span (degrees, centred on the top), end taper share and wobble.
uniform float arc_radius = 0.78;
uniform float arc_squash = 1.0;
uniform float arc_span = 120.0;
uniform float arc_center_y = 0.0;
uniform float arc_taper = 0.35;
uniform float arc_wobble = 0.0;

void vertex() {
	if (billboard) {
		vec3 centre = MODELVIEW_MATRIX[3].xyz;
		float size = length(MODEL_MATRIX[0].xyz);
		float a = roll_speed * fx_age;
		vec2 p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * size;
		VERTEX = centre + vec3(p, 0.0);
		VERTEX -= normalize(VERTEX) * view_push;
	} else {
		VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	}
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x) / TAU + 0.5;
	float edge = 1.0 - smoothstep(0.85, 1.0, r);
	float a = 0.0;
	float hot = 0.0;
	if (kind == 0) {
		a = pow(clamp(1.0 - r, 0.0, 1.0), falloff);
		hot = pow(clamp(1.0 - r, 0.0, 1.0), falloff * 3.0);
	} else if (kind == 1) {
		float n = gfx_ring_noise(vec2(ang * detail, fx_age * speed), detail);
		float n2 = gfx_ring_noise(vec2(ang * detail * 3.0, 7.0 + fx_age * speed), detail * 3.0);
		float reach = 0.15 + 0.85 * pow(n, 3.0) + 0.3 * pow(n2, 5.0);
		a = pow(clamp(1.0 - r / reach, 0.0, 1.0), falloff) + pow(clamp(1.0 - r * 2.2, 0.0, 1.0), 2.0);
		hot = pow(clamp(1.0 - r * 2.5, 0.0, 1.0), 2.0);
	} else if (kind == 2) {
		float wob = (gfx_ring_noise(vec2(ang * detail, fx_age * speed), detail) - 0.5) * width;
		float wob2 = ring_wobble * (gfx_ring_noise(vec2(ang * detail * 0.5, fx_age * speed * 0.5 + 4.0), detail * 0.5) - 0.5);
		float d = (ring_radius + wob2 - r - wob) / width;
		a = d < 0.0 ? exp(-d * d * 12.0) : exp(-d * falloff);
		hot = exp(-d * d * 20.0);
		a *= edge;
		if (ring_break > 0.0) {
			float b1 = gfx_ring_noise(vec2(ang * detail + 1.3, 3.7 + fx_age * speed * 0.12), detail);
			float b2 = gfx_ring_noise(vec2(ang * detail * 2.0 + 5.1, 8.2 + fx_age * speed * 0.2), detail * 2.0);
			float br = smoothstep(0.52, 0.62, b1 * 0.6 + b2 * 0.4);
			float m = mix(1.0, br, ring_break);
			a *= m;
			hot *= m;
		}
	} else if (kind == 3) {
		float step_t = floor(fx_age * speed);
		for (int i = 0; i < 3; i++) {
			float fi = float(i);
			float n = gfx_noise(vec2(r * detail + fi * 17.0, step_t * 3.1 + fi)) - 0.5;
			n += 0.5 * (gfx_noise(vec2(r * detail * 3.0, step_t * 7.7 + fi * 5.0)) - 0.5);
			float dir = gfx_hash(vec2(fi, step_t));
			float d = abs(fract(ang - dir + 0.5) - 0.5) * TAU * r - n * 0.22;
			a += exp(-abs(d) / (width * 0.35)) * smoothstep(0.12, 0.3, r) * (1.0 - smoothstep(0.55, 1.0, r));
		}
		hot = a * a * 0.6;
	} else if (kind == 4) {
		float warp = gfx_noise(p * 4.0) * 0.12 + gfx_noise(p * 11.0) * 0.05;
		float cells = gfx_ring_noise(vec2(ang * detail + warp * detail, r * 3.0), detail);
		float line = exp(-abs(cells - 0.5) / width);
		float spread = smoothstep(0.0, 0.3, fx_progress);
		a = line * (1.0 - smoothstep(spread * 0.5, spread * 0.95 + 0.001, r + warp));
		a += 0.35 * pow(clamp(1.0 - r * 1.6, 0.0, 1.0), 2.0);
		hot = line * pow(clamp(1.0 - r * 1.4, 0.0, 1.0), 2.0);
	} else if (kind == 5) {
		// A tight glow that starts at the sphere's rim and falls away fast.
		float wob = ring_wobble * (gfx_ring_noise(vec2(ang * detail * 0.5, fx_age * speed * 0.4), detail * 0.5) - 0.5);
		float rr = ring_radius + wob;
		float out_d = max(r - rr, 0.0);
		float mott = 0.7 + 0.3 * gfx_ring_noise(vec2(ang * detail * 0.7 + 1.3, fx_age * speed * 0.3 + 2.0), detail * 0.7);
		a = smoothstep(rr - 0.02, rr + 0.015, r) * exp(-out_d * falloff) * mott * edge;
		hot = exp(-out_d * falloff * 2.2);
	} else if (kind == 6) {
		// One thin diagonal streak across the sphere, slightly bowed, hot where it crosses the rim.
		float sa = radians(streak_angle);
		vec2 dir = vec2(cos(sa), sin(sa));
		vec2 nrm = vec2(-dir.y, dir.x);
		float along = dot(p, dir);
		float across = dot(p, nrm);
		across -= streak_curve * along * along;
		across += streak_wobble * ((gfx_noise(vec2(along * 4.5 - fx_age * speed * 0.6, 2.3)) - 0.5)
				+ 0.5 * (gfx_noise(vec2(along * 12.0 + fx_age * speed, 7.1)) - 0.5));
		float w = width * (1.0 + 0.45 * (gfx_noise(vec2(along * 3.5, fx_age * speed * 0.8 + 1.5)) - 0.5));
		float d = abs(across) / max(w, 0.0001);
		float core = exp(-d * d * falloff);
		float glow = exp(-d * 0.9) * 0.18;
		float ends = 1.0 - smoothstep(0.76, 0.96, abs(along));
		float hit = exp(-pow((abs(along) - streak_rim) / max(streak_rim_width, 0.0001), 2.0));
		float uneven = 0.78 + 0.22 * gfx_noise(vec2(along * 2.5 + 9.0, fx_age * speed * 0.4));
		a = (core + glow) * ends * uneven * (0.55 + 0.85 * hit);
		hot = clamp(core * (0.35 + 0.95 * hit), 0.0, 1.0);
	} else if (kind == 7) {
		// A thin arc over the top of the sphere: the far side of the disc bent round the hole.
		vec2 q = vec2(p.x / max(arc_radius, 0.0001), (p.y - arc_center_y) / max(arc_radius * arc_squash, 0.0001));
		float rr = length(q);
		float aa = atan(p.x, -(p.y - arc_center_y));
		float an = abs(aa) / max(radians(arc_span) * 0.5, 0.0001);
		float wob = arc_wobble * ((gfx_noise(vec2(aa * 5.0 - fx_age * speed * 0.5, 4.2)) - 0.5)
				+ 0.5 * (gfx_noise(vec2(aa * 13.0 + fx_age * speed, 8.6)) - 0.5));
		float dist = (rr - 1.0 + wob) * arc_radius;
		float d = abs(dist) / max(width, 0.0001);
		float core = exp(-d * d * falloff);
		float glow = exp(-abs(dist) / max(width * 3.0, 0.0001)) * 0.25;
		float span = 1.0 - smoothstep(1.0 - arc_taper, 1.0, an);
		float mott = 0.62 + 0.38 * gfx_noise(vec2(aa * 4.0 - fx_age * speed * 0.3, 1.7));
		a = (core + glow) * span * mott;
		hot = clamp(core * span * mott * 1.25, 0.0, 1.0);
	}
	vec3 col = mix(color_b.rgb, color_a.rgb, clamp(hot, 0.0, 1.0));
	ALBEDO = col * intensity;
	ALPHA = clamp(a * fx_fade * color_a.a, 0.0, 1.0);
}
