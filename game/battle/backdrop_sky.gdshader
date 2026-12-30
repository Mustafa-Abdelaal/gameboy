shader_type spatial;
// The sky of a MoveBackdrop: a ball around the camera seen from inside. Three colours from the horizon up, stars, and
// torn clouds on a flat layer high above the fight, which turn around the point over the target (`storm`).
render_mode unshaded, blend_mix, depth_draw_never, cull_front, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform float share = 1.0;
uniform float seconds = 0.0;
uniform vec4 color_top : source_color = vec4(0.0, 0.0, 0.05, 1.0);
uniform vec4 color_middle : source_color = vec4(0.03, 0.03, 0.12, 1.0);
uniform vec4 color_horizon : source_color = vec4(0.08, 0.07, 0.2, 1.0);
uniform vec4 color_cloud : source_color = vec4(0.02, 0.01, 0.03, 1.0);
uniform vec4 color_light : source_color = vec4(0.4, 0.3, 0.6, 1.0);
uniform float stars = 1.0;
uniform float clouds = 0.0;
uniform float star_size = 1.0;
uniform float star_share = 1.0;  // how many, next to a move's sky
uniform float star_vary = 0.0;  // 0 = all equally bright, 1 = from nearly dark to full
uniform float mist = 0.0;  // the horizon's colour lifted over the lower sky
uniform float mist_height = 0.2;
uniform vec3 storm = vec3(0.0);  // from the camera to the target
uniform float cloud_speed = 0.1;
uniform float cloud_twist = 0.0;
uniform float cloud_size = 1.0;

varying vec3 way;

void vertex() {
	way = VERTEX;
}

float torn(vec2 p) {
	float sum = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 5; i++) {
		sum += amp * gfx_noise(p);
		p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + 7.3;
		amp *= 0.5;
	}
	return sum;
}

float star_field(vec3 d, float cells, float rare) {
	vec3 a = abs(d);
	vec2 p = a.y >= a.x && a.y >= a.z ? d.xz / a.y : (a.x >= a.z ? d.zy / a.x : d.xy / a.z);
	p = (p + 3.0) * cells;
	vec2 cell = floor(p);
	float pick = gfx_hash(cell);
	vec2 at = 0.3 + 0.4 * vec2(gfx_hash(cell + 11.0), gfx_hash(cell + 23.0));
	float size = (0.05 + 0.1 * gfx_hash(cell + 5.0)) * star_size;
	float bright = 1.0 - star_vary * (1.0 - pow(gfx_hash(cell + 41.0), 2.0));
	return bright * step(1.0 - rare * star_share, pick) * (1.0 - smoothstep(size * 0.3, size, length(fract(p) - at)));
}

void fragment() {
	vec3 d = normalize(way);
	float h = d.y;
	vec3 col = mix(color_horizon.rgb, color_middle.rgb, smoothstep(-0.02, 0.22, h));
	col = mix(col, color_top.rgb, smoothstep(0.15, 0.7, h));
	if (stars > 0.0) {
		float lit = star_field(d, 34.0, 0.16) + 0.6 * star_field(d, 80.0, 0.12);
		col += vec3(0.8, 0.88, 1.0) * lit * stars * smoothstep(-0.02, 0.12, h);
	}
	if (clouds > 0.0 && h > -0.05) {
		// The layer above: near the horizon it runs away into the distance.
		float up = max(h, 0.0) + 0.09;
		vec2 p = d.xz / up - storm.xz * 0.12;
		float r = length(p);
		float turn = seconds * cloud_speed + cloud_twist * 2.0 / (0.6 + r);
		p = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p;
		p /= cloud_size;
		vec2 bend = vec2(torn(p * 0.8 + 3.0), torn(p * 0.8 + 19.0));
		float n = torn(p + bend * 2.2);
		float edge = 1.0 - clouds;
		float thick = smoothstep(edge * 0.8, edge * 0.8 + 0.16, n);
		float gap = smoothstep(edge * 0.8 + 0.12, edge * 0.8 - 0.02, n) * smoothstep(edge * 0.8 - 0.22, edge * 0.8, n);
		float near = exp(-r * 0.28);
		col = mix(col, color_cloud.rgb * (0.5 + 1.1 * torn(p * 2.3 + bend)), thick * clamp(clouds * 1.6, 0.0, 1.0));
		col += color_light.rgb * gap * (0.25 + near) * clamp(clouds * 2.0, 0.0, 1.0);
	}
	col = mix(col, color_horizon.rgb, mist * (1.0 - smoothstep(0.0, mist_height, abs(h))));
	ALBEDO = col;
	ALPHA = share;
}
