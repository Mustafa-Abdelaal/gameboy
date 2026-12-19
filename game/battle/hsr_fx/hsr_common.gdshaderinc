// Shared by every shader in hsr_fx/. Uniforms that start with `_` are the Honkai: Star Rail
// material property names, so values copy one to one. Uniforms that start with `hsr_` are ours.
// See README.md for what is read from the material and what is guessed.

uniform float _SrcBlend = 5.0;
uniform float _DstBlend = 10.0; // Unity blend factor: 10 = alpha blend, 1 = additive
uniform float _Cull = 0.0;      // Unity cull mode: 0 off, 1 front, 2 back

uniform bool hsr_billboard = false;         // face the camera (particles keep their spin)
uniform float hsr_intensity = 1.0;          // extra brightness on top of the material's own

// Stand-in for Unity's vertex colour on a plain mesh. Particles use their own COLOR as well.
instance uniform vec4 hsr_tint = vec4(1.0);

varying flat float hsr_life; // particle age 0..1; 0 on a plain mesh

mat4 hsr_billboard_matrix(mat4 view, mat4 inv_view, mat4 model, float angle) {
	mat4 world = mat4(normalize(inv_view[0]), normalize(inv_view[1]), normalize(inv_view[2]), model[3]);
	world = world * mat4(vec4(cos(angle), -sin(angle), 0.0, 0.0), vec4(sin(angle), cos(angle), 0.0, 0.0),
			vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	return view * world * mat4(vec4(length(model[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(model[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(model[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

void vertex() {
	hsr_life = INSTANCE_CUSTOM.y;
	if (hsr_billboard) {
		MODELVIEW_MATRIX = hsr_billboard_matrix(VIEW_MATRIX, INV_VIEW_MATRIX, MODEL_MATRIX, INSTANCE_CUSTOM.x);
		MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	}
}

// Unity material UVs have v pointing up: apply scale/offset (`_X_ST`) and scroll there, flip back.
vec2 hsr_uv(vec2 uv, vec4 st, vec2 speed, float time, bool clamped) {
	vec2 u = vec2(uv.x, 1.0 - uv.y) * st.xy + st.zw + speed * time;
	if (clamped) {
		u = clamp(u, vec2(0.002), vec2(0.998));
	}
	return vec2(u.x, 1.0 - u.y);
}

// A texel reduced to one value by a `_MainChannel` / `_MaskChannel` selector: the chosen colour
// channels averaged, times the texture's alpha. No colour channel chosen = the alpha alone.
float hsr_channel(vec4 texel, vec4 select) {
	float sum = select.r + select.g + select.b;
	float value = 1.0;
	if (abs(sum) > 0.0001) {
		value = dot(texel.rgb, select.rgb) / sum;
	} else if (abs(select.a) <= 0.0001) {
		value = texel.r;
	}
	return clamp(value * texel.a, 0.0, 1.0);
}

// `_MainChannelRGB`: which channels shade the colour. None chosen = flat colour.
float hsr_shade(vec4 texel, vec4 select) {
	float sum = select.r + select.g + select.b;
	if (abs(sum) > 0.0001) {
		return max(dot(texel.rgb, select.rgb) / sum, 0.0);
	}
	return select.a > 0.0 ? texel.a : 1.0;
}

// Brightness kept in the z of `_MainSpeed`; 0 means "not set".
float hsr_boost(float z) {
	return z > 0.0 ? z : 1.0;
}

// Noise around zero from a noise texture's red channel; a missing texture gives no offset.
float hsr_noise(vec4 texel) {
	return texel.r - 0.5 * texel.a;
}

bool hsr_culled(bool front_facing, float cull) {
	return (cull > 1.5 && !front_facing) || (cull > 0.5 && cull < 1.5 && front_facing);
}

// Premultiplied output: one shader covers both alpha blend and additive (`_DstBlend` 1).
vec4 hsr_blend(vec3 color, float alpha, float dst_blend) {
	float a = clamp(alpha, 0.0, 1.0);
	return vec4(color * a, abs(dst_blend - 1.0) < 0.5 ? 0.0 : a);
}
