shader_type spatial;
// A crescent of light: one clean sharp curved edge, a barely licking back, a white-cyan heart and a wide blue glow, on one
// flat sheet that turns its width to the camera.
// The whole shape is worked out here. The fist is at zero, +Y runs to the tip, the tip bends to +Z, so the sharp
// edge is the outer side, -Z.
// COLOR.r = across the sheet, COLOR.g = along it. COLOR.b = 1: the soft flame round the fist, COLOR.rg = its corner.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled, blend_mix;
#include "susanoo_common.gdshaderinc"

// 0 no blade, 1 all of it: it shoots out of the fist.
instance uniform float blades : hint_range(0.0, 1.0) = 1.0;
uniform vec3 pale_color = vec3(0.05, 1.30, 3.2);
uniform vec3 blade_color = vec3(0.0, 0.55, 2.1);
uniform vec3 glow_color = vec3(0.01, 0.0, 1.5);
// metres
uniform float tip = 9.2;
uniform float pommel = 1.4;
// how far the sharp edge and the back stand from the middle line where the blade is widest
uniform float edge_width = 0.60;
uniform float back_width = 0.52;
uniform float grip_width = 0.22;
uniform float curve = 2.6;
uniform float sway = 0.15;
// how much of its width the fire eats out of the back and out of the sharp edge
uniform float back_torn = 0.20;
uniform float edge_torn = 0.0;
uniform vec3 heart_color = vec3(0.16, 1.55, 2.9);
uniform vec3 burst_heart = vec3(0.16, 1.55, 2.9);
uniform float glow_reach = 1.7;
uniform float burst_size = 1.75;
// how much further the fist's flame reaches along the blade than to the sides
uniform float burst_long = 1.12;
// the burst is drawn as if it were this much nearer, so it covers the fist
uniform float burst_pull = 1.3;

varying float birth;
varying float height;
varying vec2 at;
varying float grown;
varying float outer;  // above 0: at.x grows toward the sharp edge

vec3 middle(float y) {
	float t = max((y + pommel) / (tip + pommel), 0.0);
	return vec3(0.0, y, curve * pow(t, 2.1) - sway * sin(PI * min(t, 1.0)));
}

void vertex() {
	birth = UV2.y;
	// they go out while the arms burn, so none is left hanging in the air
	grown = blades * smoothstep(0.86, 1.0, build) * (1.0 - smoothstep(0.25, 0.55, going()));
	outer = 1.0;
	float room = max(edge_width, back_width) + glow_reach;
	if (COLOR.b > 0.5) {
		at = (COLOR.rg * 2.0 - 1.0) * (burst_size * burst_long + glow_reach * 0.6);
		vec2 ahead = (mat3(MODELVIEW_MATRIX) * vec3(0.0, 1.0, 0.0)).xy;
		ahead = length(ahead) > 0.01 ? normalize(ahead) : vec2(0.0, 1.0);
		vec3 centre = (MODELVIEW_MATRIX * vec4(middle(0.5), 1.0)).xyz;
		centre.xy += (vec2(ahead.y, -ahead.x) * at.x + ahead * at.y) * min(1.0, grown * 5.0);
		POSITION = PROJECTION_MATRIX * vec4(centre, 1.0);
		vec4 near = PROJECTION_MATRIX * vec4(centre * (1.0 - burst_pull / length(centre)), 1.0);
		POSITION.z = near.z / near.w * POSITION.w;
		height = (MODEL_MATRIX * vec4(0.0, 0.5, 0.0, 1.0)).y;
	} else {
		float y = mix(-pommel - glow_reach, tip + glow_reach, COLOR.g);
		at = vec2((COLOR.r * 2.0 - 1.0) * room, y);
		float out_now = y > 0.0 ? grown : min(1.0, grown * 4.0);
		vec3 along = (middle(y + 0.1) - middle(y - 0.1)) / 0.2;
		vec3 here = middle(y) * out_now;
		vec3 centre = (MODELVIEW_MATRIX * vec4(here, 1.0)).xyz;
		vec3 side = cross(normalize(mat3(MODELVIEW_MATRIX) * along), normalize(centre));
		side = side / max(length(side), 0.001) * smoothstep(0.0, 0.3, length(side));
		outer = dot(side, mat3(MODELVIEW_MATRIX) * vec3(0.0, 0.0, -1.0)) >= 0.0 ? 1.0 : -1.0;
		centre += side * at.x * min(1.0, grown * 3.0);
		POSITION = PROJECTION_MATRIX * vec4(centre, 1.0);
		height = (MODEL_MATRIX * vec4(here, 1.0)).y;
	}
}

// How far one side of the blade reaches from the middle line at this height, metres: widest at a third, then one long taper to a point.
float width_at(float y, float widest) {
	float s = clamp((y - 0.2) / (tip - 0.2), 0.0, 1.0);
	float body = smoothstep(0.0, 0.30, s) * pow(1.0 - s, 0.80) * 1.33;
	float root = grip_width * (1.0 - smoothstep(0.0, 0.5, s));
	return max(widest * body, root) * smoothstep(-pommel, -pommel + 0.8, y);
}

void fragment() {
	float left = left_over(birth, height, vec3(at, 0.0), going());
	if (left < 0.0 || grown <= 0.001) {
		discard;
	}
	float inside;  // metres from the ragged edge, above 0 in the flame
	float beyond = 0.0;  // metres past either end
	if (COLOR.b > 0.5) {
		// round behind the fist, drawn out along the blade; the fire runs that way too
		float far = length(vec2(at.x, at.y > 0.0 ? at.y / burst_long : at.y));
		float lick = noise3(vec3(at.x * 1.7, at.y * 1.0 - TIME * 3.4, birth * 40.0)) * 0.65
				+ noise3(vec3(at.x * 3.8, at.y * 2.0 - TIME * 5.2, 8.0)) * 0.35;
		float flicker = 0.90 + 0.20 * noise3(vec3(TIME * 9.0, birth * 60.0, 2.0));
		// torn into uneven tongues on every side, never twice the same
		vec2 way = at / max(length(at), 0.01);
		float big = noise3(vec3(way * 2.1, TIME * 6.0 + birth * 40.0));
		float small = noise3(vec3(way * 5.2 + 4.0, TIME * 9.0 + birth * 25.0));
		// points, not waves: each tongue ends in a spike
		float tongue = pow(1.0 - abs(big * 2.0 - 1.0), 1.5) * 0.55 + pow(1.0 - abs(small * 2.0 - 1.0), 1.5) * 0.45;
		inside = burst_size * flicker * (0.52 + 0.62 * tongue + 0.45 * (lick - 0.5)) - far;
	} else {
		float torn = noise3(vec3(at.x * 2.4, at.y * 0.75 - TIME * 3.0, birth * 40.0)) * 0.6
				+ noise3(vec3(at.x * 5.5, at.y * 1.7 - TIME * 4.5, 3.0)) * 0.4;
		bool sharp = at.x * outer > 0.0;
		float wide = width_at(at.y, sharp ? edge_width : back_width);
		inside = wide * (1.0 - (sharp ? edge_torn : back_torn) * torn * smoothstep(0.3, 1.8, at.y)) - abs(at.x);
		beyond = max(max(at.y - tip, -pommel - at.y), 0.0);
	}
	float soft = length(vec2(max(-inside, 0.0), beyond));
	float glow = pow(max(0.0, 1.0 - soft / glow_reach), 2.6) * 0.55;
	float flame = smoothstep(0.0, 0.04, inside) * step(beyond, 0.0);
	// from the edge inward: a thin blue rim, cyan, and the white-cyan heart that runs the whole length
	float deep = smoothstep(0.01, 0.10, inside);
	float mottle = cloud(vec3(at.x * 1.6, at.y * 0.6 - TIME * 2.0, 1.0));
	vec3 hot = mix(blade_color, pale_color, deep);
	if (COLOR.b > 0.5) {  // a thin blue rim round a flat pale heart, as on the blade
		flame = smoothstep(0.0, 0.07, inside);
		hot = mix(blade_color, pale_color, smoothstep(0.05, 0.22, inside));
		hot = mix(hot, burst_heart, smoothstep(0.16, 0.48, inside));
	} else {
		hot = mix(hot, heart_color, smoothstep(0.08, 0.30, inside) * mix(0.72, 1.0, smoothstep(0.25, 0.55, mottle)));
	}
	// the sheet ends in nothing on every side
	float room = max(edge_width, back_width) + glow_reach;
	float rim = COLOR.b > 0.5 ? smoothstep(burst_size * burst_long + glow_reach * 0.6, burst_size * burst_long, length(at))
			: smoothstep(room, room - 0.5, abs(at.x)) * smoothstep(glow_reach, glow_reach - 0.5, beyond);
	ALBEDO = mix(glow_color, hot, flame);
	ALPHA = max(glow, flame) * rim * smoothstep(0.0, 0.06, left);
}
