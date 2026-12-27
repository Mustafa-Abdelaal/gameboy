shader_type spatial;
// Motion blur for a body that shoots along: smears the picture inside a soft oval, along the node's own +Z (the way it
// travels), so the body drags a trail of itself behind it. Godot's screen copy holds only the solid scene, so the
// see-through effects are not smeared: render_priority below theirs leaves them sharp on top, above theirs hides them.
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float metres = 1.2;          // how far the picture is dragged back along the way
uniform float height_share = 0.6;    // the oval's height, share of its width
uniform float keeps = 1.5;           // above 1 the body itself stays clearer than its trail
uniform float clear = 0.45;         // how much of the unsmeared picture shows through, so the body can still be read
uniform float edge = 0.45;            // the soft rim, share of the radius
uniform float to_centre = 0.0;       // above 0: every spot is dragged toward the node instead, by this share of its distance

const int STEPS = 20;

varying flat vec2 way;
varying flat vec2 middle;

void vertex() {
	vec3 centre = MODELVIEW_MATRIX[3].xyz;
	vec3 ahead = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz) * metres;
	vec4 from = PROJECTION_MATRIX * vec4(centre, 1.0);
	vec4 to = PROJECTION_MATRIX * vec4(centre + ahead, 1.0);
	way = (to.xy / to.w - from.xy / from.w) * vec2(0.5, -0.5);
	middle = from.xy / from.w * vec2(0.5, -0.5) + 0.5;
	VERTEX = centre + vec3(VERTEX.xy * vec2(1.0, height_share) * length(MODEL_MATRIX[0].xyz), 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	if (r > 1.0) {
		discard;
	}
	float shake = gfx_hash(floor(FRAGCOORD.xy)); // breaks the steps up into grain
	vec2 drag = to_centre > 0.0 ? (middle - SCREEN_UV) * to_centre : way;
	vec3 sum = vec3(0.0);
	float all = 0.0;
	for (int i = 0; i < STEPS; i++) {
		float k = (float(i) + shake) / float(STEPS);
		float weight = pow(1.0 - k, keeps);
		sum += textureLod(screen_tex, SCREEN_UV + drag * fx_fade * k, 0.0).rgb * weight;
		all += weight;
	}
	ALBEDO = mix(sum / all, textureLod(screen_tex, SCREEN_UV, 0.0).rgb, clear);
	ALPHA = smoothstep(1.0, 1.0 - edge, r) * smoothstep(0.0, 0.2, fx_fade);
}
