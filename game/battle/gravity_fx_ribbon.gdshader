shader_type spatial;
// A ribbon along the layer's own X axis (size = its length in metres) that always turns its flat side to the camera.
// kind 0: a streak of light, soft at both sides. 1: a thin continuous line of lightning that starts at the -X end.
// 2: a spear: wide at the -X end, narrowing to a sharp point that flies to the +X end.
// `cover` 0 adds light, 1 paints over what is behind.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform int kind = 0;
uniform float width = 0.4;       // metres, edge to edge (lightning: room for its bends)
uniform vec3 color_core : source_color = vec3(1.0);
uniform vec3 color_body : source_color = vec3(0.3, 0.6, 1.0);
uniform vec3 color_edge : source_color = vec3(0.05, 0.1, 0.8);
uniform float intensity = 1.5;
uniform float cover = 0.6;
uniform float core = 0.4;        // streak and spear: share of the width that is white-hot
uniform float grain = 0.4;       // streak and spear: how much long thin lines break up the light
uniform float speed = 4.0;       // how fast those lines run toward +X, lengths per second
uniform float reach_by = 0.35;   // share of the life until the far end is reached
uniform float leave_from = 0.6;  // share of the life after which the light leaves from the near end
uniform float line = 0.012;      // lightning: half thickness of the core in metres
uniform float glow = 0.06;       // lightning: how far its glow reaches in metres
uniform float jag = 0.6;         // lightning: how far it bends, as a share of the width
uniform float bends = 5.0;       // lightning: big bends along it
uniform float jumps = 12.0;      // lightning: new shapes per second
uniform float near_soft = 0.0;   // share of the length over which the near (-X) end fades in; 0 = it starts at full strength
uniform float far_soft = 0.0;    // lightning: share of the length over which the far (+X) end fades out; 0 = cut off square
uniform bool joined = false;     // lightning: its bends meet exactly (off: small steps can show where two bends meet)
uniform float seed = 0.0;

varying float wide;

void vertex() {
	vec3 a = (MODEL_MATRIX * vec4(-0.5, 0.0, 0.0, 1.0)).xyz;
	vec3 b = (MODEL_MATRIX * vec4(0.5, 0.0, 0.0, 1.0)).xyz;
	vec3 p = mix(a, b, VERTEX.x + 0.5);
	vec3 side = cross(normalize(b - a), normalize(CAMERA_POSITION_WORLD - p));
	side /= max(length(side), 0.001);
	wide = width;
	p += side * VERTEX.y * width;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

// Bends between random points: -1 to 1.
float zigzag(float x, float k) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	// The hash gives another number for the slightest difference, so the next point must be worked out the way its own
	// stretch will work it out.
	float next = joined ? floor(x + 1.0) : i + 1.0;
	return mix(gfx_hash(vec2(i, k)), gfx_hash(vec2(next, k)), f) * 2.0 - 1.0;
}

void fragment() {
	float u = UV.x;
	float v = (UV.y - 0.5) * 2.0;
	float head = clamp(fx_progress / max(reach_by, 0.001), 0.0, 1.0);
	float tail = clamp((fx_progress - leave_from) / max(1.0 - leave_from, 0.001), 0.0, 1.0);
	float light = 0.0;
	float hot = 0.0;
	if (kind == 1) {
		float k = floor(fx_age * jumps) * 7.0 + seed;
		float pinned = smoothstep(0.0, 0.25, u);
		float path = (zigzag(u * bends, k) * 0.72 + zigzag(u * bends * 3.1, k + 3.0) * 0.2 + zigzag(u * bends * 9.0, k + 5.0) * 0.05) * jag * pinned;
		float d = abs(v - path) * wide * 0.5;
		float thin = mix(1.0, 0.35, u);
		hot = 1.0 - smoothstep(line * thin * 0.5, line * thin * 1.5, d);
		light = max(hot, 0.55 * exp(-d / (glow * thin)));
		float shown_to = far_soft > 0.0 ? 1.0 - smoothstep(head - far_soft, head, u) : step(u, head);
		hot *= far_soft > 0.0 ? shown_to : 1.0;
		light *= shown_to * smoothstep(tail - 0.2, tail, u + (1.0 - step(0.001, tail))) * (1.0 - smoothstep(0.85, 1.0, abs(v)));
	} else {
		float lines = gfx_noise(vec2(u * 3.0 - fx_age * speed * 3.0 + seed, v * 9.0 + seed)) * 0.6 + gfx_noise(vec2(u * 7.0 - fx_age * speed * 7.0, v * 23.0)) * 0.4;
		float half_wide = 1.0;
		float x = u;
		if (kind == 2) {
			x = u / max(head, 0.001);
			half_wide = clamp(1.0 - x, 0.0, 1.0) * 0.98 + 0.02 * step(x, 1.0);
			light = step(x, 1.0);
		} else {
			light = smoothstep(0.0, 0.25, u) * smoothstep(1.0, 0.7, u) * smoothstep(head + 0.02, head - 0.1, u * (1.0 - step(1.0, head)));
		}
		float d = abs(v) / max(half_wide, 0.001);
		float frayed = d + grain * (lines - 0.35) * smoothstep(0.1, 0.8, d);
		float body = 1.0 - smoothstep(core, 1.0, frayed);
		hot = 1.0 - smoothstep(core * 0.7, core * 1.15, frayed);
		light *= body * smoothstep(tail - 0.25, tail + 0.05, u + (1.0 - step(0.001, tail)));
		light *= 1.0 - smoothstep(0.9, 1.0, abs(v));
	}
	if (near_soft > 0.0) {
		float shown = smoothstep(0.0, near_soft, u);
		light *= shown;
		hot *= shown;
	}
	light = clamp(light, 0.0, 1.0);
	vec3 col = mix(color_edge, color_body, smoothstep(0.1, 0.65, light));
	col = mix(col, color_core, hot);
	float alpha = light * fx_fade;
	ALBEDO = col * intensity * alpha;
	ALPHA = alpha * cover;
}
