shader_type spatial;
// Brows and lashes seen through the hero's own fringe (close-ups, H09 2.8 and 5.4). A see-through second
// draw of a face mesh: only where the fringe wrote stencil 4, and its depth is pulled toward the camera by
// `reach`, so anything farther in front than that (a hand, a weapon, another fighter) still hides it.
// Every number comes from content/presentation/close_up_look.tres through FaceCloseUp.
render_mode ambient_light_disabled, cull_back, blend_mix, depth_draw_never, shadows_disabled;
stencil_mode read, compare_equal, 4;

#include "res://game/battle/dissolve.gdshaderinc"

global uniform vec3 toon_ambient;

instance uniform float hit_flash : instance_index(0) = 0.0;
instance uniform vec4 face_light : instance_index(6) = vec4(0.0);    // w 1: the close-up light is on
instance uniform vec4 face_level : instance_index(7) = vec4(1.0);    // rgb: its level
instance uniform float through_fade : instance_index(8) = 0.0;       // 0 from the side or behind

uniform sampler2D base_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float alpha_cut = 0.0;
uniform bool whole = true;
uniform vec4 areas[4];          // uv: xy from, zw to
uniform float dark_below = 0.0;
uniform float reach = 0.0;
uniform float shade = 1.0;
uniform float lift = 0.0;       // metres up: the second copy that thickens a hair-thin brow
uniform vec4 tint : source_color = vec4(1.0);   // darkens brows that would vanish against pale hair

varying flat float v_on;


void vertex() {
	v_dissolve_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX + vec3(0.0, lift, 0.0), 1.0);
	view_pos.xyz *= max(0.0, 1.0 - reach / max(length(view_pos.xyz), 0.001));
	POSITION = PROJECTION_MATRIX * view_pos;
}


void fragment() {
	vec4 base = texture(base_tex, UV);
	bool shown = whole;
	for (int i = 0; i < 4; i++) {
		shown = shown || (all(greaterThan(UV, areas[i].xy)) && all(lessThan(UV, areas[i].zw)));
	}
	shown = shown || dot(base.rgb, vec3(0.2126, 0.7152, 0.0722)) < dark_below;
	if (!shown || base.a < alpha_cut || through_fade <= 0.0 || (dissolve > 0.0 && dissolve_margin() < 0.0)) {
		discard;
	}
	v_on = face_light.w;
	vec3 colour = base.rgb * tint.rgb;
	ALBEDO = colour * (1.0 - hit_flash);
	EMISSION = colour * (toon_ambient + (face_light.w > 0.5 ? face_level.rgb : vec3(0.0))) * (1.0 - hit_flash);
	ALPHA = through_fade * (1.0 - hit_flash);  // the flash of the hair under it shows
}


void light() {
	if (LIGHT_IS_DIRECTIONAL && v_on < 0.5) {
		DIFFUSE_LIGHT += shade * LIGHT_COLOR / PI;
	}
}
