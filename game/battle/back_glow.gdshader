// A soft round light that always faces the camera and sits behind the middle of the node.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 glow_color : source_color;
uniform float depth;

void vertex() {
	vec4 middle = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	POSITION = PROJECTION_MATRIX * vec4(middle.xyz + vec3(VERTEX.xy, -depth), 1.0);
}

void fragment() {
	float out_from_middle = length(UV * 2.0 - 1.0);
	ALBEDO = glow_color.rgb;
	ALPHA = glow_color.a * (1.0 - smoothstep(0.0, 1.0, out_from_middle));
}
