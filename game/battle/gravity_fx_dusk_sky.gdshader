shader_type spatial;
// "Glasswing Dusk", our own effect: a sky of its own around the arena, seen from inside a big ball: indigo falling to plum and coral,
// drifting cloud bands, an eclipsed sun and two thin hoops of light turning across it.
render_mode unshaded, blend_mix, depth_draw_never, cull_front, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform vec4 color_top : source_color = vec4(0.05, 0.025, 0.13, 1.0);
uniform vec4 color_mid : source_color = vec4(0.34, 0.06, 0.3, 1.0);
uniform vec4 color_horizon : source_color = vec4(0.93, 0.34, 0.34, 1.0);
uniform vec4 color_cloud : source_color = vec4(0.14, 0.03, 0.12, 1.0);
uniform vec4 color_light : source_color = vec4(1.0, 0.74, 0.38, 1.0);
uniform vec4 color_hoop : source_color = vec4(0.35, 0.9, 0.8, 1.0);
uniform vec3 sun_dir = vec3(1.0, 0.22, -0.45);
uniform float sun_size = 0.14;
uniform float corona_intensity = 2.2;
uniform float cloud_speed = 0.12;
uniform float brightness = 1.0;

varying vec3 local_dir;

void vertex() {
	local_dir = VERTEX;
}

float hoop(vec3 d, vec3 normal, float thickness) {
	return exp(-pow(dot(d, normalize(normal)) / thickness, 2.0));
}

void fragment() {
	vec3 d = normalize(local_dir);
	float h = d.y;
	float ang = atan(d.z, d.x) / TAU + 0.5;
	vec3 col = mix(color_horizon.rgb, color_mid.rgb, smoothstep(-0.04, 0.22, h));
	col = mix(col, color_top.rgb, smoothstep(0.18, 0.65, h));
	col = mix(col, color_top.rgb * 0.6, smoothstep(0.0, -0.3, h));
	float n = gfx_ring_noise(vec2(ang * 9.0 + fx_age * cloud_speed, h * 22.0), 9.0) * 0.65
			+ gfx_ring_noise(vec2(ang * 27.0 - fx_age * cloud_speed * 2.0, h * 60.0), 27.0) * 0.35;
	float cloud = smoothstep(0.48, 0.75, n) * smoothstep(-0.05, 0.06, h) * (1.0 - smoothstep(0.25, 0.55, h));
	col = mix(col, color_cloud.rgb, cloud * 0.8);
	col += color_light.rgb * smoothstep(0.62, 0.8, n) * cloud * (1.0 - smoothstep(0.02, 0.2, h)) * 0.5;
	vec3 sun = normalize(sun_dir);
	vec3 right = normalize(cross(sun, vec3(0.0, 1.0, 0.0)));
	vec2 p = vec2(dot(d, right), dot(d, cross(right, sun))) / sun_size;
	float r = dot(d, sun) > 0.0 ? length(p) : 99.0;
	float turn = atan(p.y, p.x) / TAU + 0.5;
	float ray = pow(gfx_ring_noise(vec2(turn * 24.0, fx_age * 0.5), 24.0), 3.0);
	float corona = exp(-abs(r - 1.0) * 7.0) + exp(-max(r - 1.0, 0.0) * 1.4) * (0.2 + ray * 0.9);
	col += color_light.rgb * corona * step(0.96, r) * corona_intensity;
	col = mix(col, color_top.rgb * 0.25, 1.0 - smoothstep(0.93, 0.99, r));
	float a = fx_age * 0.07;
	float ring = hoop(d, vec3(sin(a) * 0.35, 1.0, 0.45), 0.0035) + hoop(d, vec3(-0.55, 0.85, cos(a) * 0.3), 0.0025);
	float beads = 0.55 + 0.45 * step(0.5, fract(ang * 90.0 + fx_age * 0.6));
	col += color_hoop.rgb * ring * beads * 1.3 * smoothstep(0.0, 0.1, h);
	vec2 grid = vec2(ang * 420.0, h * 130.0);
	vec2 cell = floor(grid);
	float dot_shape = 1.0 - smoothstep(0.12, 0.34, length(fract(grid) - 0.5));
	float star = step(0.975, gfx_hash(cell)) * dot_shape * smoothstep(0.25, 0.55, h);
	col += vec3(star) * (0.5 + 0.5 * sin(fx_age * 4.0 + gfx_hash(cell + 7.0) * TAU));
	ALBEDO = col * brightness;
	ALPHA = clamp(fx_fade, 0.0, 1.0);
}
