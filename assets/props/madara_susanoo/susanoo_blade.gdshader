shader_type spatial;
// A flame blade: pale cyan with ragged fire edges and a wide blue glow, on one flat sheet that turns its width to the camera.
// The whole shape is worked out here. The fist is at zero, +Y runs to the tip, +Z is the cutting side the curve swings to.
// COLOR.r = across the sheet, COLOR.g = along it. COLOR.b = 1: the round burst at the fist, COLOR.rg = its corner.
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
uniform float half_width = 1.35;
uniform float grip_width = 0.24;
uniform float curve = 3.0;
uniform float sway = 0.7;
uniform float glow_reach = 1.7;
uniform float burst_size = 1.7;
// the burst is drawn as if it were this much nearer, so it covers the fist
uniform float burst_pull = 1.3;

varying float birth;
varying float height;
varying vec2 at;
varying float grown;

vec3 middle(float y) {
	float t = clamp((y + pommel) / (tip + pommel), 0.0, 1.1);
	return vec3(0.0, y, curve * pow(t, 2.1) - sway * sin(PI * min(t * 1.2, 1.0)));
}

void vertex() {
	birth = UV2.y;
	// they go out while the arms burn, so none is left hanging in the air
	grown = blades * smoothstep(0.86, 1.0, build) * (1.0 - smoothstep(0.25, 0.55, going()));
	float room = half_width + glow_reach;
	if (COLOR.b > 0.5) {
		at = (COLOR.rg * 2.0 - 1.0) * (burst_size + glow_reach * 0.6);
		vec3 centre = (MODELVIEW_MATRIX * vec4(middle(0.5), 1.0)).xyz;
		centre.xy += at * min(1.0, grown * 5.0);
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
		centre += side * at.x * min(1.0, grown * 3.0);
		POSITION = PROJECTION_MATRIX * vec4(centre, 1.0);
		height = (MODEL_MATRIX * vec4(here, 1.0)).y;
	}
}

// Half the width of the blade at this height, metres.
float width_at(float y) {
	float s = clamp((y - 0.6) / (tip - 0.6), 0.0, 1.0);
	return (grip_width + half_width * pow(max(0.0, sin(PI * pow(s, 0.62))), 0.8)) * (1.0 - pow(s, 10.0)) * smoothstep(-pommel, -pommel + 0.8, y);
}

void fragment() {
	float left = left_over(birth, height, vec3(at, 0.0), going());
	if (left < 0.0 || grown <= 0.001) {
		discard;
	}
	float inside;  // metres from the ragged edge, above 0 in the flame
	float beyond = 0.0;  // metres past either end
	if (COLOR.b > 0.5) {
		float far = length(at);
		vec2 way = at / max(far, 0.001);
		vec3 p = vec3(way * 2.6, far * 0.9 - TIME * 2.2);
		float lick = noise3(p) * 0.62 + noise3(p * vec3(2.6, 2.6, 1.7) + 4.0) * 0.38;
		inside = burst_size * (0.34 + 0.95 * lick * lick) - far;
	} else {
		float torn = noise3(vec3(at.x * 2.4, at.y * 0.75 - TIME * 3.0, birth * 40.0)) * 0.6
				+ noise3(vec3(at.x * 5.5, at.y * 1.7 - TIME * 4.5, 3.0)) * 0.4;
		float wide = width_at(at.y);
		inside = wide * (1.0 - 0.75 * torn * smoothstep(0.3, 1.8, at.y)) - abs(at.x);
		beyond = max(max(at.y - tip * 0.97, -pommel - at.y), 0.0);
	}
	float soft = length(vec2(max(-inside, 0.0), beyond));
	float glow = pow(max(0.0, 1.0 - soft / glow_reach), 2.2) * 0.62;
	float flame = smoothstep(0.0, 0.10, inside) * step(beyond, 0.0);
	float deep = smoothstep(0.05, 0.40, inside);
	float mottle = cloud(vec3(at.x * 1.6, at.y * 0.9 - TIME * 2.0, 1.0));
	vec3 hot = mix(blade_color, pale_color, deep * smoothstep(0.30, 0.58, mottle));
	ALBEDO = mix(glow_color, hot, flame);
	ALPHA = max(glow, flame) * smoothstep(0.0, 0.06, left);
}
