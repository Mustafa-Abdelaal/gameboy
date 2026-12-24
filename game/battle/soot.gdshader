shader_type spatial;
// Smudges on a face (WornLook): drawn over the finished skin and multiplied with it, so they sit in the same light.
// The picture is thrown onto the face from the front, so it needs no texture coordinates and fits every head.
render_mode unshaded, blend_mul, depth_draw_never, cull_back, fog_disabled, shadows_disabled;

uniform sampler2D mask : filter_linear_mipmap, repeat_disable, hint_default_black;  // r = where the soot is
uniform vec4 color : source_color = vec4(0.2, 0.18, 0.18, 1.0);
uniform mat4 to_face;        // world -> the square of the face, 1 = its side, 0 = its middle, +z = out of the face
uniform float amount = 0.0;

varying vec3 at;


void vertex() {
	at = (to_face * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}


void fragment() {
	vec2 uv = vec2(at.x + 0.5, 0.5 - at.y);
	float there = at.z > 0.0 ? textureLod(mask, uv, 0.0).r : 0.0;
	ALBEDO = mix(vec3(1.0), color.rgb, there * amount);
}
