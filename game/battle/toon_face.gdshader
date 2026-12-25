shader_type spatial;
// Honkai: Star Rail style face shading (build item B16): the nose and cheek shadow comes from the
// face map's alpha (a threshold per UV column), not from the mesh's normals, so it stays hand-drawn
// looking. Method: docs/research/results/06-toon-shader-and-hsr-look.md "Face shadow (SDF)" and
// Appendix A. The head bone's world forward and right arrive as instance uniforms (CombatantView
// writes them every tick). Everything else (rim, ambient, emission, hit flash, tint) matches
// toon_body.gdshader and uses the same uniform names. That part is copied, not shared: the body
// shader is left untouched. Every number below is a fallback; real values come from a ToonSurface /
// ToonPreset through ToonLook (content/presentation/toon/*.tres).
render_mode ambient_light_disabled, cull_disabled;

#include "res://game/battle/dissolve.gdshaderinc"

global uniform vec4 toon_rim_color;     // rgb: rim light colour (linear), a: its energy
global uniform vec3 toon_rim_dir;       // world direction the rim light comes FROM (unit length)
global uniform vec3 toon_ambient;       // stage ambient colour x energy (linear)

instance uniform float hit_flash = 0.0;
instance uniform vec3 flash_color = vec3(1.0);
instance uniform vec4 tint = vec4(1.0, 1.0, 1.0, 0.0);
instance uniform vec3 head_forward = vec3(0.0, 0.0, 1.0);   // world space, from the head bone
instance uniform vec3 head_right = vec3(1.0, 0.0, 0.0);     // world space, the character's own right

// Close-up (FaceCloseUp): a light of its own, no cast shadow and a cap. All zero = the stage's light.
instance uniform vec4 face_light : instance_index(6) = vec4(0.0);   // xyz: where it comes FROM (world), w: 1 = on
instance uniform vec4 face_level : instance_index(7) = vec4(1.0);   // rgb: its level, a: the most light the skin takes

varying vec4 v_close;                                               // rgb: room left for effect lamps, a: 1 = close-up

uniform sampler2D base_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;   // rgb colour, a = emission mask
uniform sampler2D face_map : filter_linear, repeat_disable, hint_default_white;                        // a = shadow threshold per column
uniform vec4 shadow_color : source_color = vec4(0.75, 0.62, 0.66, 1.0);   // light multiplier in shadow
uniform float softness : hint_range(0.0, 0.2) = 0.01;
uniform bool flip_u = false;              // mirror U for the face map lookup (Face_Mask is built mirrored)
uniform vec4 nose_area = vec4(0.0);      // face map uv: xy from, zw to; its painted shadow is faded
uniform float nose_strength : hint_range(0.0, 1.0) = 1.0;
uniform float shadow_receive : hint_range(0.0, 1.0) = 1.0;
uniform float ambient_strength = 1.0;

uniform float emission_threshold : hint_range(0.0, 1.0) = 0.5;
uniform float emission_strength = 0.0;
uniform vec4 emission_tint : source_color = vec4(1.0);
uniform float bloom_boost = 0.0;
uniform float rim_width : hint_range(0.0, 1.0) = 0.35;
uniform float rim_softness : hint_range(0.001, 0.5) = 0.05;
uniform float rim_strength = 1.0;


// The painted nose and cheek shadow for a light from L (world): the light multiplier of this pixel.
vec3 face_shade(vec3 L, vec2 uv, float shadow) {
	vec3 f = normalize(head_forward);
	vec3 r = normalize(head_right);
	vec3 up = normalize(cross(f, r));
	vec3 lp = normalize(L - dot(L, up) * up + vec3(1e-5));          // light flattened onto the head's horizontal plane
	bool light_on_right = dot(lp, r) > 0.0;
	float u = flip_u ? 1.0 - uv.x : uv.x;
	vec2 fuv = vec2(light_on_right ? 1.0 - u : u, uv.y);
	float thr = texture(face_map, fuv).a;
	float fdl = dot(f, lp) * 0.5 + 0.5;
	float lit = smoothstep(1.0 - thr - softness, 1.0 - thr + softness, fdl) * shadow;
	if (all(greaterThan(fuv, nose_area.xy)) && all(lessThan(fuv, nose_area.zw))) {
		lit = mix(shadow, lit, nose_strength);   // a cast shadow still falls on the nose
	}
	return mix(shadow_color.rgb, vec3(1.0), lit);
}


void vertex() {
	v_dissolve_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}


void fragment() {
	vec4 base = texture(base_tex, UV);
	vec3 albedo = mix(base.rgb, tint.rgb, tint.a);

	vec3 emit = vec3(0.0);
	if (emission_strength > 0.0 && base.a > emission_threshold) {
		float e = (base.a - emission_threshold) / max(0.001, 1.0 - emission_threshold);
		emit += albedo * e * emission_strength * emission_tint.rgb;
	}
	emit += albedo * toon_ambient * ambient_strength;
	vec3 rim_dir_view = normalize((VIEW_MATRIX * vec4(toon_rim_dir, 0.0)).xyz);
	float fres = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float band = smoothstep(1.0 - rim_width - rim_softness, 1.0 - rim_width + rim_softness, fres);
	float side = clamp(dot(NORMAL, rim_dir_view) * 2.0 + 0.5, 0.0, 1.0);
	emit += toon_rim_color.rgb * toon_rim_color.a * band * side * rim_strength;
	emit *= 1.0 + bloom_boost;
	v_close = vec4(0.0);
	if (face_light.w > 0.5) {
		vec3 lit_by = face_shade(face_light.xyz, UV, 1.0) * face_level.rgb;
		v_close = vec4(max(vec3(face_level.a) - lit_by - toon_ambient * ambient_strength, vec3(0.0)), 1.0);
		emit = min(emit + albedo * lit_by, vec3(face_level.a));
	}

	ALBEDO = mix(albedo, vec3(0.0), hit_flash);
	EMISSION = mix(emit, flash_color, hit_flash);

	if (dissolve > 0.0) {
		float margin = dissolve_margin();
		if (margin < 0.0) {
			discard;
		}
		if (margin < dissolve_edge_width) {
			ALBEDO = vec3(0.0);
			EMISSION = dissolve_edge_color.rgb;
		}
	}
}


void light() {
	if (LIGHT_IS_DIRECTIONAL && v_close.a < 0.5) {
		vec3 L = normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz);   // world space, towards the light
		DIFFUSE_LIGHT += face_shade(L, UV, mix(1.0, ATTENUATION, shadow_receive)) * LIGHT_COLOR / PI;
	} else if (!LIGHT_IS_DIRECTIONAL) {
		// Any other light (effect omni lights) only lights a soft band, like the body shader.
		float hl = dot(NORMAL, LIGHT) * 0.5 + 0.5;
		DIFFUSE_LIGHT += smoothstep(0.5, 1.0, hl) * ATTENUATION * LIGHT_COLOR / PI;
		if (v_close.a > 0.5) {
			DIFFUSE_LIGHT = min(DIFFUSE_LIGHT, v_close.rgb);
		}
	}
}
