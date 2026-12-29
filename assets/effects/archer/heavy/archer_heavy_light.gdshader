shader_type spatial;
// The light of Archer's heavy shot, laid over arena and fighters and under every other effect. It works out where each
// point of the picture stands, so the blast behind the enemy really lights the side that faces it: his coat, the ground,
// the enemy. Before it: dark while the arrow sits in the enemy. After it: a scorched, glowing star on the ground.
// It only darkens (ALPHA) and adds light (ALBEDO), and never paints the picture again: the copy of the screen it reads
// has no see-through things in it, so painting it back would wipe out the move's own sky and ground (MoveBackdrop).
// `age` = seconds since the move began (an AnimationPlayer in the scene drives it). The scene stands at the enemy.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

#include "archer_heavy_shared.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_picture : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec4 fire : source_color = vec4(1.0, 0.42, 0.1, 1.0);
uniform vec4 frost : source_color = vec4(0.2, 0.62, 1.0, 1.0);
uniform float pierce_at = 2.78;
uniform float blast_at = 3.08;
uniform float calm_at = 4.1;   // the blast's light starts to go
uniform float gone_at = 4.8;   // and is gone
uniform float scar_gone_at = 5.2;
uniform float scar_metres = 4.2;
uniform vec4 floor_colour : source_color = vec4(0.5, 0.4, 0.38, 1.0);

varying flat vec3 middle;
varying flat float floor_y;

void vertex() {
	middle = MODEL_MATRIX[3].xyz;
	floor_y = 0.0; // the arena floor: the scene rides with the enemy, who may be in the air
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	vec3 seen = texture(screen, SCREEN_UV).rgb;
	float deep = texture(depth_picture, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, deep, 1.0);
	vec3 eye = v.xyz / v.w;
	vec3 at = (INV_VIEW_MATRIX * vec4(eye, 1.0)).xyz;
	float solid = step(0.00001, deep) * step(-eye.z, 90.0);
	vec3 eye_at = INV_VIEW_MATRIX[3].xyz;
	vec3 facing = normalize(cross(dFdy(at), dFdx(at)) + vec3(0.0, 0.00001, 0.0));
	facing *= sign(dot(facing, eye_at - at));
	// The move's own ground leaves no depth: where nothing solid stands, the floor is worked out from the line of sight.
	vec3 look = normalize(at - eye_at);
	float down = (floor_y - eye_at.y) / min(look.y, -0.0001);
	float bare = (1.0 - solid) * step(look.y, -0.001) * step(down, 90.0);
	if (bare > 0.5) {
		at = eye_at + look * down;
		facing = vec3(0.0, 1.0, 0.0);
		seen = floor_colour.rgb;
		solid = 1.0;
	}

	float t = age - blast_at;
	float on = step(0.0, t);
	float flash = on * exp(-max(t, 0.0) / 0.16);
	float burn = on * (1.0 - smoothstep(calm_at, gone_at, age)) * (0.86 + 0.14 * sin(age * 31.0) * sin(age * 17.0));
	float hush = smoothstep(pierce_at + 0.02, pierce_at + 0.08, age) * (1.0 - on);

	// The blast stands 1.6 m high over the enemy's place.
	vec3 way = middle + vec3(0.0, 1.6, 0.0) - at;
	float far = length(way);
	float meets = clamp(dot(facing, way / max(far, 0.01)) * 1.15 + 0.12, 0.0, 1.0);
	float near = 1.0 / (1.0 + far * far / 46.0);
	vec3 lit = fire.rgb * meets * near * (2.3 * burn + 5.0 * flash);
	vec3 glow = (seen * 1.1 + 0.035) * lit * solid;
	float dark = 1.0 - (1.0 - 0.72 * hush) * (1.0 - 0.5 * burn * solid * (1.0 - meets));
	// While the arrow sits in him, only its cold light is left.
	float cold = 1.0 / (1.0 + far * far / 2.0);
	glow += (seen + 0.03) * frost.rgb * cold * 1.6 * hush * solid;

	// The scar: a burnt star with glowing cracks that cool down.
	vec2 flat_way = at.xz - middle.xz;
	float r = length(flat_way) / scar_metres;
	float floor_here = solid * step(abs(at.y - floor_y), 0.09) * step(r, 1.0);
	if (floor_here > 0.0 && t > 0.0) {
		vec2 dir = flat_way / max(length(flat_way), 0.001);
		float rays = fbm(dir * 5.5 + 3.0) * 0.75 + fbm(dir * 15.0) * 0.45;
		float burnt = smoothstep(0.12, -0.16, r - rays * 0.95);
		float crack = pow(1.0 - abs(fbm(flat_way * 2.3) * 2.0 - 1.0), 14.0) + pow(1.0 - abs(fbm(flat_way * 5.1 + 9.0) * 2.0 - 1.0), 20.0) * 0.6;
		float stays = 1.0 - smoothstep(gone_at - 0.35, scar_gone_at, age);
		float hot = 1.0 - smoothstep(blast_at + 0.5, scar_gone_at - 0.15, age);
		dark = 1.0 - (1.0 - dark) * (1.0 - burnt * stays * 0.75);
		glow *= 1.0 - burnt * stays * 0.6;
		glow += fire.rgb * crack * burnt * hot * stays * 3.2;
		glow += fire.rgb * burnt * hot * exp(-r * 5.0) * 0.9;
	}
	ALBEDO = glow;
	ALPHA = dark;
}
