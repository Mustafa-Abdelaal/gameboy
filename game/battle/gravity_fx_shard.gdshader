shader_type spatial;
// One baked crystal mesh (GravityFxLayer.Shape.MESH): every shard in it shoots out of its own base,
// a little past its size and back, the ones far from the root last.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"
#include "res://game/battle/gravity_fx_shard.gdshaderinc"

uniform float spread_time = 0.35;
uniform float grow_time = 0.3;
uniform float overshoot = 0.12;

void vertex() {
	float late = CUSTOM0.w * spread_time;
	float t = fx_age - late;
	float x = clamp(t / max(grow_time, 0.001), 0.0, 1.0);
	float grow = 1.0 - pow(1.0 - x, 3.0) + sin(x * PI) * overshoot;
	float metres = length(MODEL_MATRIX[0].xyz);
	VERTEX = mix(CUSTOM0.xyz, VERTEX, grow) + shard_break(NORMAL, UV2.y) / max(metres, 0.0001);
	edges = CUSTOM1.xyz * metres;
	soft_normal = mat3(MODELVIEW_MATRIX) * (COLOR.rgb * 2.0 - 1.0);
	heat = 1.0 - smoothstep(0.0, cool_time, t - grow_time * 0.5);
	pale = step(1.0 - pale_share, fract(CUSTOM0.x * 7.31 + CUSTOM0.z * 3.17));
}

void fragment() {
	if (shard_lost(UV2.y)) {
		discard;
	}
	ALBEDO = shard_colour(NORMAL, VIEW, TANGENT, BINORMAL, UV, UV2);
}
