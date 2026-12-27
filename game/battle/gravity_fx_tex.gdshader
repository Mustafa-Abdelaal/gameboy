shader_type spatial;
// Light drawn with a picture, soft everywhere: a quad (mode 0), a beam on a tube (1), a ball or dome on a sphere (2)
// or a band round a tube (3, the picture runs round it).
// Tubes and spheres fade out toward their outline, so there is never a hard edge; beams thin to a point at both ends;
// nothing is sliced by the floor. `cover` 0 adds light, 1 paints over what is behind (so it reads on bright sand).
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://game/battle/gravity_fx_common.gdshaderinc"

uniform int mode = 0;
uniform sampler2D tex : repeat_enable, filter_linear_mipmap, hint_default_white;
uniform bool billboard = true;
uniform vec3 color_core : source_color = vec3(1.0);
uniform vec3 color_body : source_color = vec3(0.3, 0.6, 1.0);
uniform vec3 color_edge : source_color = vec3(0.1, 0.15, 0.6);
uniform float intensity = 1.0;
uniform float cover = 0.5;
uniform float softness = 1.5;   // tubes and spheres: how fast the light falls toward the outline
uniform float core_at = 0.75;   // how strong the light must be before it turns to the core colour
uniform float fill = 0.35;      // light the shape keeps where the picture is dark
uniform float rim = 0.0;        // spheres: extra light on the outline band
uniform vec2 repeat = vec2(1.0, 1.0);  // picture repeats along and around
uniform float speed = 0.0;      // picture repeats per second along the shape
uniform float taper = 0.15;     // beams: share of each end that thins away
uniform float roll_speed = 0.0;
uniform float floor_fade = 0.25; // metres above the floor over which it fades in; 0 = none

varying float along;
varying float world_y;

void vertex() {
	along = VERTEX.y + 0.5;
	if (mode == 1) {
		float thin = smoothstep(0.0, taper * 2.0, along) * smoothstep(0.0, taper, 1.0 - along);
		VERTEX.xz *= mix(0.05, 1.0, sqrt(thin));
	}
	if (mode == 0 && billboard) {
		float a = roll_speed * fx_age;
		float size = length(MODEL_MATRIX[0].xyz);
		vec2 p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * size;
		vec3 centre = MODEL_MATRIX[3].xyz;
		vec3 right = INV_VIEW_MATRIX[0].xyz;
		vec3 up = INV_VIEW_MATRIX[1].xyz;
		world_y = (centre + right * p.x + up * p.y).y;
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right * size, 0.0), vec4(up * size, 0.0), vec4(INV_VIEW_MATRIX[2].xyz * size, 0.0), MODEL_MATRIX[3]);
		VERTEX.xy = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy;
		MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	} else {
		world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	}
}

void fragment() {
	float a;
	if (mode == 0) {
		vec4 t = texture(tex, UV);
		a = max(t.r, max(t.g, t.b)) * t.a;
		a *= 1.0 - smoothstep(0.8, 1.0, length((UV - 0.5) * 2.0));
	} else {
		float facing = pow(clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), softness);
		vec2 uv = mode == 1 ? vec2(along * repeat.x - fx_age * speed, UV.x * repeat.y)
				: mode == 3 ? vec2(UV.x * repeat.x - fx_age * speed, clamp(UV.y * 2.0, 0.0, 1.0) * repeat.y)
				: vec2(UV.x * repeat.x + fx_age * speed, UV.y * repeat.y - fx_age * speed * 0.5);
		vec4 t = texture(tex, uv);
		float picture = max(t.r, max(t.g, t.b)) * t.a;
		a = facing * (fill + (1.0 - fill) * picture * 2.0);
		if (mode == 1 || mode == 3) {
			a *= smoothstep(0.0, taper, along) * smoothstep(0.0, taper, 1.0 - along);
		}
		float band = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
		a += rim * pow(band, 3.0) * (1.0 - smoothstep(0.85, 1.0, band)) * (0.5 + picture);
	}
	a = clamp(a, 0.0, 1.0);
	if (floor_fade > 0.0) {
		a *= smoothstep(0.0, floor_fade, world_y);
	}
	vec3 col = mix(color_edge, color_body, smoothstep(0.05, core_at * 0.7, a));
	col = mix(col, color_core, smoothstep(core_at * 0.7, core_at + 0.2, a));
	float alpha = a * fx_fade;
	ALBEDO = col * intensity * alpha;
	ALPHA = alpha * cover;
}
