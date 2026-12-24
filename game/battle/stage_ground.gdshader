shader_type spatial;
// The painted ground of a stage with a floor_mesh: one map for the middle, a tiled close-up texture over it, and the
// mesh's own colours for everything beyond. One draw call from the fighters' feet to the horizon.
// The mesh carries: COLOR the paint, UV the stone texture of cliffs, UV2.x 1 = cliff or wall, UV2.y how hazy (0 to 1).
render_mode specular_disabled, cull_back;

uniform sampler2D ground_map : source_color, repeat_disable, filter_linear_mipmap_anisotropic;  // alpha 1 = trodden hard
uniform sampler2D detail_map : repeat_enable, filter_linear_mipmap_anisotropic;                 // red hard earth, green loose, blue stones
uniform sampler2D stone_map : repeat_enable, filter_linear_mipmap;
uniform float map_metres = 48.0;
uniform float detail_metres = 5.0;
uniform float detail_hard = 1.0;
uniform float detail_loose = 0.7;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 haze_color : source_color = vec3(0.62, 0.53, 0.5);
uniform vec3 shade_color : source_color = vec3(0.3, 0.27, 0.42);  // light that still reaches a shaded side

varying vec3 at;
varying vec3 paint;

void vertex() {
	at = VERTEX;
	paint = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec2 uv = at.xz / map_metres + 0.5;
	vec2 stretch_x = dFdx(at.xz);
	vec2 stretch_y = dFdy(at.xz);
	vec3 color = paint;
	if (UV2.x > 0.5) {
		color *= 0.35 + 1.3 * texture(stone_map, UV).r;
	} else {
		vec2 off = abs(uv - 0.5);
		float beyond = smoothstep(0.36, 0.49, max(length(off), max(off.x, off.y)));
		float hard = 0.0;
		if (beyond < 1.0) {
			vec4 map = textureGrad(ground_map, uv, stretch_x / map_metres, stretch_y / map_metres);
			color = mix(map.rgb, paint, beyond);
			hard = map.a * (1.0 - beyond);
		}
		vec3 detail = textureGrad(detail_map, at.xz / detail_metres, stretch_x / detail_metres, stretch_y / detail_metres).rgb - 0.5;
		// A second, turned and larger copy hides the repeat.
		mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * (1.0 / (detail_metres * 2.7));
		vec3 wide = textureGrad(detail_map, turn * at.xz, turn * stretch_x, turn * stretch_y).rgb - 0.5;
		float grain = mix((detail.g * 0.6 + wide.b * 0.7) * detail_loose, (detail.r + wide.r * 0.6) * detail_hard, hard);
		color *= tint * max(1.0 + grain * 2.2, 0.0);
	}
	ALBEDO = max(mix(color, haze_color, UV2.y), vec3(0.0));  // max(): see stage_stone.gdshader
	ROUGHNESS = 1.0;
}

void light() {
	float lit = smoothstep(-0.15, 0.6, dot(NORMAL, LIGHT)) * ATTENUATION;
	vec3 toned = LIGHT_IS_DIRECTIONAL ? mix(mix(shade_color, vec3(1.0), lit), vec3(0.8), UV2.y) : vec3(lit);
	DIFFUSE_LIGHT += toned * LIGHT_COLOR / PI;
}
