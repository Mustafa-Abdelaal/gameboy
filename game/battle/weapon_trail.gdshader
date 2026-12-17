shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// B23 weapon trail ribbon. UV.x = age of the slice (0 new, 1 at the end of its life), UV.y = 0 at
// the base edge and 1 at the tip edge. Every number comes from the WeaponTrailLook.
uniform vec4 base_color : source_color = vec4(1.0, 0.4, 0.1, 0.2);
uniform vec4 tip_color : source_color = vec4(1.0, 0.9, 0.6, 0.9);
uniform float brightness = 1.5;
uniform float fade_power = 1.5;
uniform float edge_softness = 0.5;

void fragment() {
	float fade = pow(clamp(1.0 - UV.x, 0.0, 1.0), fade_power);
	vec4 c = mix(base_color, tip_color, UV.y);
	ALBEDO = c.rgb * brightness;
	float edge = 1.0;
	if (edge_softness > 0.0) {
		edge = smoothstep(0.0, edge_softness, UV.y) * smoothstep(0.0, edge_softness, 1.0 - UV.y);
	}
	ALPHA = c.a * fade * edge;
}
