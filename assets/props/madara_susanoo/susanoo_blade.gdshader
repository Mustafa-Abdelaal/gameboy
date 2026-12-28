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
uniform vec3 wisp_color = vec3(0.0, 0.22, 2.2);
uniform vec3 burst_heart = vec3(0.16, 1.55, 2.9);
uniform vec3 burst_second = vec3(0.01, 0.80, 2.7);
uniform float glow_reach = 1.7;
// the flame at the fist: how big, how far up the blade from the hand it sits, and how far its tongues reach past it
uniform float burst_size = 1.15;
uniform float burst_at = 1.15;
uniform float burst_tongue = 0.95;
uniform float burst_spike = 0.42;
// the burst is drawn as if it were this much nearer, so it covers the thumb side of the fist
uniform float burst_pull = 1.8;
// the root of the blade is fire too: how much wider it is there, and how far up the blade that goes
uniform float root_fire = 0.62;
uniform float root_long = 2.9;

varying float birth;
varying float height;
varying vec2 at;
varying float grown;
varying vec2 rise;  // the way the fire of the fist licks, on the sheet
varying float outer;  // above 0: at.x grows toward the sharp edge

vec3 middle(float y) {
	float t = max((y + pommel) / (tip + pommel), 0.0);
	return vec3(0.0, y, curve * pow(t, 2.1) - sway * sin(PI * min(t, 1.0)));
}

// half the width of the sheet the fist's flame is drawn on
float burst_room() {
	return burst_size + burst_tongue + 0.75;
}

void vertex() {
	birth = UV2.y;
	// they go out while the arms burn, so none is left hanging in the air
	grown = blades * smoothstep(0.86, 1.0, build) * (1.0 - smoothstep(0.25, 0.55, going()));
	outer = 1.0;
	float room = max(edge_width, back_width) + glow_reach;
	if (COLOR.b > 0.5) {
		at = (COLOR.rg * 2.0 - 1.0) * burst_room();
		vec2 ahead = (mat3(MODELVIEW_MATRIX) * vec3(0.0, 1.0, 0.0)).xy;
		ahead = length(ahead) > 0.01 ? normalize(ahead) : vec2(0.0, 1.0);
		// up in the picture, and a little toward the tip
		rise = normalize(vec2(-ahead.x, ahead.y) + vec2(0.0, 0.45));
		vec3 centre = (MODELVIEW_MATRIX * vec4(middle(burst_at), 1.0)).xyz;
		centre.xy += (vec2(ahead.y, -ahead.x) * at.x + ahead * at.y) * min(1.0, grown * 5.0);
		POSITION = PROJECTION_MATRIX * vec4(centre, 1.0);
		vec4 near = PROJECTION_MATRIX * vec4(centre * (1.0 - burst_pull / length(centre)), 1.0);
		POSITION.z = near.z / near.w * POSITION.w;
		height = (MODEL_MATRIX * vec4(0.0, burst_at, 0.0, 1.0)).y;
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
	// the fire of the fist runs into the blade
	float flare = root_fire * exp(-pow(max(y - 0.6, 0.0) / root_long, 2.0)) * smoothstep(-0.4, 0.7, y);
	return max(widest * body, root + flare) * smoothstep(-pommel, -pommel + 0.8, y);
}

void fragment() {
	float left = left_over(birth, height, vec3(at, 0.0), going());
	if (left < 0.0 || grown <= 0.001) {
		discard;
	}
	float inside;  // metres from the ragged edge, above 0 in the flame
	float beyond = 0.0;  // metres past either end
	float wisp = 0.0;
	float streak = 0.0;
	if (COLOR.b > 0.5) {
		// a ball of fire whose tongues all run one way, long and thin, as if the hand moved through it
		float along = dot(at, rise);
		float side = dot(at, vec2(rise.y, -rise.x));
		float seed = birth * 40.0;
		// the ball leans and swells, never a circle
		float swell = noise3(vec3(at * 0.8, TIME * 1.7 + seed)) - 0.5;
		side += (noise3(vec3(along * 1.1 - TIME * 3.0, side * 0.5, seed)) - 0.5) * 0.75;
		// narrower toward the end it burns to, round at the other
		float far = length(vec2(side * (1.02 + 0.30 * clamp(along / burst_size, -0.4, 1.4)), along * 0.92));
		float big = noise3(vec3(side * 1.9, along * 0.42 - TIME * 2.6, seed + 3.0));
		float fine = noise3(vec3(side * 4.6, along * 0.95 - TIME * 4.4, seed + 9.0));
		float tongue = pow(1.0 - abs(big * 2.0 - 1.0), 1.4) * 0.62 + pow(1.0 - abs(fine * 2.0 - 1.0), 1.4) * 0.38;
		// longer on the side the fire runs to
		float reach = burst_tongue * mix(0.42, 1.0, smoothstep(-0.9, 0.9, along / burst_size));
		// short spikes on every side, by the direction from the middle
		vec2 way = at / max(length(at), 0.01);
		float spike = noise3(vec3(way * 3.6, TIME * 3.4 + seed));
		spike = pow(1.0 - abs(spike * 2.0 - 1.0), 2.2) * smoothstep(0.4, 1.0, length(at) / burst_size);
		inside = burst_size * (0.76 + 0.45 * swell) + reach * (tongue - 0.42) + burst_spike * (spike - 0.2) - far;
		// blue scraps torn off it, darker than the ball
		float rag = noise3(vec3(side * 2.7, along * 0.7 - TIME * 3.3, seed + 17.0)) * 0.6 + fine * 0.4;
		wisp = smoothstep(0.0, 0.05, inside + reach * (1.35 * rag - 0.34));
		streak = noise3(vec3(side * 3.4, along * 0.38 - TIME * 2.2, seed + 23.0)) * 0.65 + noise3(vec3(side * 8.0, along * 0.8 - TIME * 3.0, seed)) * 0.35;
	} else {
		float torn = noise3(vec3(at.x * 2.4, at.y * 0.75 - TIME * 3.0, birth * 40.0)) * 0.6
				+ noise3(vec3(at.x * 5.5, at.y * 1.7 - TIME * 4.5, 3.0)) * 0.4;
		bool sharp = at.x * outer > 0.0;
		float wide = width_at(at.y, sharp ? edge_width : back_width);
		inside = wide * (1.0 - (sharp ? edge_torn : back_torn) * torn * smoothstep(0.3, 1.8, at.y)) - abs(at.x);
		// ragged where it is still the fire of the fist
		float fiery = exp(-pow(max(at.y - 0.6, 0.0) / root_long, 2.0));
		float teeth = noise3(vec3(abs(at.x) * 0.8 - TIME * 1.2, at.y * 2.6 - TIME * 4.0, birth * 40.0 + (sharp ? 5.0 : 0.0))) * 0.55
				+ noise3(vec3(abs(at.x) * 1.6 - TIME * 2.0, at.y * 6.0 - TIME * 6.0, birth * 40.0 + (sharp ? 8.0 : 3.0))) * 0.45;
		inside -= fiery * root_fire * 0.95 * (1.0 - pow(1.0 - abs(teeth * 2.0 - 1.0), 1.4));
		beyond = max(max(at.y - tip, -pommel - at.y), 0.0);
	}
	float soft = length(vec2(max(-inside, 0.0), beyond));
	float glow = pow(max(0.0, 1.0 - soft / glow_reach), 2.6) * 0.55;
	float flame = smoothstep(0.0, 0.04, inside) * step(beyond, 0.0);
	// from the edge inward: a thin blue rim, cyan, and the white-cyan heart that runs the whole length
	float deep = smoothstep(0.01, 0.10, inside);
	float mottle = cloud(vec3(at.x * 1.6, at.y * 0.6 - TIME * 2.0, 1.0));
	vec3 hot = mix(blade_color, pale_color, deep);
	if (COLOR.b > 0.5) {  // two tones in long streaks, then the darker blue scraps, then the glow
		flame = smoothstep(0.0, max(fwidth(inside), 0.01) * 1.5, inside);
		vec3 ball = mix(burst_second, burst_heart, smoothstep(0.38, 0.54, streak) * smoothstep(0.10, 0.45, inside));
		ball = mix(blade_color, ball, smoothstep(0.02, 0.16, inside));
		hot = mix(wisp_color, ball, flame);
		flame = max(flame, wisp * 0.80);
	} else {
		hot = mix(hot, heart_color, smoothstep(0.08, 0.30, inside) * mix(0.72, 1.0, smoothstep(0.25, 0.55, mottle)));
	}
	// the sheet ends in nothing on every side
	float room = max(edge_width, back_width) + glow_reach;
	float rim = COLOR.b > 0.5 ? smoothstep(burst_room(), burst_room() - 0.7, length(at))
			: smoothstep(room, room - 0.5, abs(at.x)) * smoothstep(glow_reach, glow_reach - 0.5, beyond);
	ALBEDO = mix(glow_color, hot, flame);
	ALPHA = max(glow, flame) * rim * smoothstep(0.0, 0.06, left);
}
