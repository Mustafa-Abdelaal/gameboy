shader_type spatial;
// One cluster of crystal shards, each growing out of its own base after its own delay.
render_mode unshaded, blend_mix, depth_draw_always, cull_disabled, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"
#include "res://game/battle/gravity_fx_crystal.gdshaderinc"

uniform float grow_time = 0.3;
uniform float overshoot = 0.14;

void vertex() {
	float t = fx_age - CUSTOM0.a;
	float x = clamp(t / max(grow_time, 0.001), 0.0, 1.0);
	float grow = 1.0 - pow(1.0 - x, 3.0) + sin(x * PI) * overshoot;
	VERTEX = CUSTOM0.xyz + (VERTEX - CUSTOM0.xyz) * grow;
	heat = 1.0 - smoothstep(0.0, cool_time, t - grow_time * 0.5);
}

void fragment() {
	ALBEDO = crystal_colour(NORMAL, VIEW, COLOR.rgb, UV);
	ALPHA = clamp(fx_fade, 0.0, 1.0);
}
