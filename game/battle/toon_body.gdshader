shader_type spatial;
// Honkai: Star Rail style shading for a character's body, hair, cloth and weapon (build item B15).
// Method and constants: docs/research/results/06-toon-shader-and-hsr-look.md section 2.1 (steps 1 to 4,
// 7 and 8) and Appendix A; the hit flash is Appendix C of result 10.
// Every number below is a fallback: the real values come from a ToonPreset / ToonSurface
// (game/content_types/toon_preset.gd, toon_surface.gd) through ToonLook, so they are tuned in
// content/presentation/toon/*.tres and never here.
// The engine's own ambient light is off, so shadows stay a flat colour; the stage ambient comes
// back through the global uniform toon_ambient. The shadow ramp is read per material ID from the
// light map's alpha (floor(8 x alpha)). A surface can carry a second texture set that is picked by
// the UV: a UV x above 1 means "use set 2, at x - 1" (Welt's body is built that way).
render_mode ambient_light_disabled, cull_disabled;

#include "res://game/battle/dissolve.gdshaderinc"

// --- Global uniforms, written by StageBuilder from the stage's StageData -----------------------
global uniform vec4 toon_rim_color;     // rgb: rim light colour (linear), a: its energy
global uniform vec3 toon_rim_dir;       // world direction the rim light comes FROM (unit length)
global uniform vec3 toon_ambient;       // stage ambient colour x energy (linear)

// --- Per fighter (instance uniforms, set by CombatantView) --------------------------------------
instance uniform float hit_flash = 0.0;                          // 0 none .. 1 fully the flash colour
instance uniform vec3 flash_color = vec3(1.0);                   // linear, may go above 1 (HDR)
instance uniform vec4 tint = vec4(1.0, 1.0, 1.0, 0.0);           // boss phase tint: rgb, a = strength
instance uniform vec4 edge_glow = vec4(0.0);                    // thin glowing silhouette: rgb linear, a = strength
instance uniform float glow_boost = 1.0;                         // multiplies the glow_key parts
instance uniform float eye_shut_l = 0.0;                         // 1: fill the eye hole (alpha_cut) again, for a shut eye; keyed by the face library
instance uniform float eye_shut_r = 0.0;                         // the character's right eye: the left half of the face picture

// Close-up (FaceCloseUp), set on face meshes only: evenly lit, no cast shadow and a cap. 0 = the stage's light.
instance uniform vec4 face_light : instance_index(6) = vec4(0.0);   // w: 1 = on
instance uniform vec4 face_level : instance_index(7) = vec4(1.0);   // rgb: the level, a: the most light it takes
varying vec4 v_close;                                               // rgb: room left for effect lamps, a: 1 = close-up

// --- Textures -----------------------------------------------------------------------------------
uniform sampler2D base_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;   // rgb colour, a = emission mask
uniform sampler2D base_tex_2 : source_color, filter_linear_mipmap, repeat_enable, hint_default_white; // second set (UV x above 1)
uniform sampler2D light_map : filter_linear, repeat_enable, hint_default_white;    // r spec/rim mask, g AO, b spec threshold, a material ID
uniform sampler2D light_map_2 : filter_linear, repeat_enable, hint_default_white;
uniform sampler2D ramp_warm : source_color, filter_linear, repeat_disable, hint_default_white;
uniform sampler2D ramp_cool : source_color, filter_linear, repeat_disable, hint_default_white;

// --- Switches -----------------------------------------------------------------------------------
uniform bool has_second_set = false;
uniform bool has_light_map = true;        // false: AO 0.5, material ID 0, no specular (unused now: faces use toon_face.gdshader)
uniform bool single_material = false;     // hair: the ramp has one material
uniform bool use_vertex_ao = false;       // AO x vertex colour red (Welt's glb has no vertex colours)
uniform float alpha_cut : hint_range(0.0, 1.0) = 0.0;   // above 0: texels with less alpha are cut out (Alice's upper face has eye holes); 0 = off

// --- Recolour (SkinRecolour), per material ID like the specular --------------------------------
uniform bool dyed = false;
uniform vec4 dye[16];                     // rgb linear, a = strength; the picture keeps its light and dark

// --- Shadow and ramp ----------------------------------------------------------------------------
uniform float warm_amount : hint_range(0.0, 1.0) = 1.0;   // 1 warm ramp, 0 cool ramp
uniform float ramp_scale = 0.85;                          // ramp position = u x scale + offset
uniform float ramp_offset = 0.15;
uniform float shadow_receive : hint_range(0.0, 1.0) = 1.0; // how much the cast shadow darkens
uniform float ambient_strength = 1.0;                      // share of the stage ambient this surface takes

// --- Specular, per material ID (index = ID, plus 8 for the second set) --------------------------
uniform float spec_shininess[16];
uniform float spec_roughness[16];
uniform float spec_strength[16];
uniform vec4 spec_color[16];

// --- Emission, bloom, rim -----------------------------------------------------------------------
uniform float emission_threshold : hint_range(0.0, 1.0) = 0.5;
uniform float emission_strength = 0.0;
uniform vec4 emission_tint : source_color = vec4(1.0);
uniform float bloom_boost = 0.0;
uniform float rim_width : hint_range(0.0, 1.0) = 0.35;
uniform float rim_softness : hint_range(0.001, 0.5) = 0.05;
uniform float rim_strength = 1.0;
uniform vec4 glow_key : source_color = vec4(0.0, 0.0, 0.0, 1.0);  // colours near this glow
uniform float glow_key_range = 0.2;
uniform float glow_key_strength = 0.0;
uniform float edge_glow_width = 0.25;
uniform float edge_glow_strength = 1.0;

varying flat int v_id;          // material ID 0..7 (ramp row)
varying flat int v_spec_index;  // 0..15 (ID plus 8 for the second set)
varying float v_ao;
varying float v_spec_mask;
varying float v_spec_thr;


vec2 ramp_uv(float u, int id) {
	float rows = single_material ? 1.0 : 8.0;
	float v_unity = (float(id) + 0.5) / rows;
	return vec2(clamp(u, 0.0, 1.0), 1.0 - v_unity);   // Unity's V = 0 is the bottom row, Godot's is the top
}


void vertex() {
	v_dissolve_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}


void fragment() {
	bool second = has_second_set && UV.x >= 1.0;
	vec2 uv = second ? vec2(UV.x - 1.0, UV.y) : UV;
	vec4 base1 = texture(base_tex, uv);
	vec4 base2 = texture(base_tex_2, uv);
	vec4 base = second ? base2 : base1;
	if (alpha_cut > 0.0 && base.a < alpha_cut && (uv.x < 0.5 ? eye_shut_r : eye_shut_l) < 0.95) {
		discard;
	}

	vec4 lm = vec4(1.0, 0.5, 0.0, 0.0);
	int id = 0;
	if (has_light_map) {
		vec4 lm1 = texture(light_map, uv);
		vec4 lm2 = texture(light_map_2, uv);
		lm = second ? lm2 : lm1;
		// The ID is read with a nearest sample, so a filtered edge never makes a wrong ID.
		ivec2 size1 = textureSize(light_map, 0);
		ivec2 size2 = textureSize(light_map_2, 0);
		float a1 = texelFetch(light_map, clamp(ivec2(uv * vec2(size1)), ivec2(0), size1 - 1), 0).a;
		float a2 = texelFetch(light_map_2, clamp(ivec2(uv * vec2(size2)), ivec2(0), size2 - 1), 0).a;
		float a = second ? a2 : a1;
		id = single_material ? 0 : clamp(int(floor(a * 8.0)), 0, 7);
	}
	v_id = id;
	v_spec_index = id + (second ? 8 : 0);
	v_ao = lm.g * mix(1.0, COLOR.r, use_vertex_ao ? 1.0 : 0.0);
	v_spec_mask = has_light_map ? lm.r : 0.0;
	v_spec_thr = lm.b;

	if (dyed) {
		vec4 d = dye[v_spec_index];
		base.rgb = mix(base.rgb, d.rgb * max(base.r, max(base.g, base.b)), d.a);
	}
	vec3 albedo = mix(base.rgb, tint.rgb, tint.a);

	// Emission: glowing parts are where the base alpha passes the threshold.
	vec3 emit = vec3(0.0);
	if (emission_strength > 0.0 && base.a > emission_threshold) {
		float e = (base.a - emission_threshold) / max(0.001, 1.0 - emission_threshold);
		emit += albedo * e * emission_strength * emission_tint.rgb;
	}
	if (glow_key_strength > 0.0) {
		float off = distance(sqrt(base.rgb), sqrt(glow_key.rgb));
		float keyed = 1.0 - smoothstep(glow_key_range * 0.5, glow_key_range, off);
		emit += albedo * keyed * glow_key_strength * glow_boost;
	}
	// Ambient comes back as a flat share of the stage's ambient colour.
	emit += albedo * toon_ambient * ambient_strength;
	// Fresnel rim from the stage's rim light, only on the side that faces it, masked by the light map's R.
	vec3 rim_dir_view = normalize((VIEW_MATRIX * vec4(toon_rim_dir, 0.0)).xyz);
	float fres = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float band = smoothstep(1.0 - rim_width - rim_softness, 1.0 - rim_width + rim_softness, fres);
	float side = clamp(dot(NORMAL, rim_dir_view) * 2.0 + 0.5, 0.0, 1.0);
	emit += toon_rim_color.rgb * toon_rim_color.a * band * side * lm.r * rim_strength;
	emit *= 1.0 + bloom_boost;
	emit += edge_glow.rgb * edge_glow.a * edge_glow_strength * smoothstep(1.0 - edge_glow_width - rim_softness, 1.0 - edge_glow_width + rim_softness, fres);
	v_close = vec4(0.0);
	if (face_light.w > 0.5) {
		vec2 ruv = ramp_uv(1.0, id);
		vec3 lit_by = mix(texture(ramp_cool, ruv).rgb, texture(ramp_warm, ruv).rgb, warm_amount) * face_level.rgb;
		v_close = vec4(max(vec3(face_level.a) - lit_by - toon_ambient * ambient_strength, vec3(0.0)), 1.0);
		emit = min(emit + albedo * lit_by, vec3(face_level.a));
	}

	// Hit flash, at the very end: albedo toward black, emission to the flash colour (result 10 Appendix C).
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
	float hl = dot(NORMAL, LIGHT) * 0.5 + 0.5;                   // half-lambert
	float shadow = LIGHT_IS_DIRECTIONAL ? mix(1.0, ATTENUATION, shadow_receive) : 1.0;  // the key light's cast shadow
	float u = min(1.0, 4.0 * hl * v_ao * shadow);
	u = max(0.001, u) * ramp_scale + ramp_offset;
	if (v_ao < 0.05) { u = 0.0; }
	if (v_ao > 0.95) { u = 1.0; }
	if (LIGHT_IS_DIRECTIONAL && v_close.a < 0.5) {
		// The key light goes through the ramp, so a shadow is a colour, not black.
		vec2 ruv = ramp_uv(u, v_id);
		vec3 ramp = mix(texture(ramp_cool, ruv).rgb, texture(ramp_warm, ruv).rgb, warm_amount);
		DIFFUSE_LIGHT += ramp * LIGHT_COLOR / PI;
		// Specular: Blinn-Phong with a soft threshold from the light map's B.
		vec3 h = normalize(VIEW + LIGHT);
		float s = pow(max(dot(NORMAL, h), 0.01), max(spec_shininess[v_spec_index], 0.01)) * shadow;
		float t = 1.0 - v_spec_thr;
		float r = max(spec_roughness[v_spec_index], 0.001);
		float spec = smoothstep(t - r, t + r, s) * v_spec_mask * spec_strength[v_spec_index];
		SPECULAR_LIGHT += spec_color[v_spec_index].rgb * ALBEDO * spec * LIGHT_COLOR / PI;
	} else if (!LIGHT_IS_DIRECTIONAL) {
		// Any other light (effect omni lights) only lights a soft band.
		DIFFUSE_LIGHT += smoothstep(0.5, 1.0, u) * ATTENUATION * LIGHT_COLOR / PI;
		if (v_close.a > 0.5) {
			DIFFUSE_LIGHT = min(DIFFUSE_LIGHT, v_close.rgb);
		}
	}
}
