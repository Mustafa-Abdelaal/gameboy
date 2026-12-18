shader_type spatial;
// The spotlight of an ultimate's takeover: the cone of light (only its far side is drawn, so it stands
// behind the hero and never washes over her) and, with `pool`, the circle of light on the floor.
render_mode unshaded, blend_add, depth_draw_never, cull_front, shadows_disabled, fog_disabled;

uniform vec4 color : source_color = vec4(1.0);
uniform float strength = 0.0;
uniform bool pool = false;
uniform float height = 1.0;
uniform float pool_soft_start = 0.0;  // share of the pool's radius where its edge starts to fade
uniform float beam_top_strength = 1.0;  // the cone's brightness at the lamp, 1 = as at the floor

varying float rise;  // 0 at the floor end of the cone, 1 at the lamp

void vertex() {
	rise = VERTEX.y / height + 0.5;
}

void fragment() {
	float shape;
	if (pool) {
		shape = 1.0 - smoothstep(pool_soft_start, 1.0, length(UV - 0.5) * 2.0);
	} else {
		float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
		shape = facing * facing * mix(1.0, beam_top_strength, rise);
	}
	ALBEDO = color.rgb;
	ALPHA = color.a * shape * strength;
}
