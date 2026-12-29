shader_type spatial;
// A shield's thin mark (ShieldMarkLook): a hexagon line with a small shield crest in it. It faces the camera and is
// moved a little toward it. `flash` lights it up on a hit. The quad is larger than the hexagon, so the shine never reaches its edge.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 color : source_color = vec4(0.7, 0.75, 1.0, 1.0);
uniform float line = 0.03;
uniform float strength = 0.6;
uniform float crest_share = 0.6;
uniform float shine = 0.3;
uniform float flash = 0.0;
uniform float toward_camera = 0.3;
uniform float room = 1.6;  // how much larger the quad is than the hexagon

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 middle = MODEL_MATRIX[3].xyz;
	middle += normalize(INV_VIEW_MATRIX[3].xyz - middle) * toward_camera * size;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, vec4(middle, 1.0));
}

// Distance to the outline of a hexagon that stands on its point.
float hexagon(vec2 p, float r) {
	vec2 q = abs(p);
	return max(q.x, q.x * 0.5 + q.y * 0.8660254) - r;
}

// Distance to the outline of a kite shield: straight on top, round sides that meet in a point below.
float crest(vec2 p) {
	vec2 q = vec2(abs(p.x), p.y);
	float sides = length(q - vec2(-0.22, 0.06)) - 0.4;
	return max(max(sides, q.x - 0.17), q.y - 0.18);
}

float stroke(float away, float wide) {
	float soft = max(fwidth(away), 0.0001);
	return 1.0 - smoothstep(wide, wide + soft * 1.5, abs(away));
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * room;
	float outer = hexagon(p, 0.5);
	float inner = crest(p);
	float thin = line * 0.5;
	float lines = max(stroke(outer, thin), stroke(inner, thin * 0.8) * crest_share);
	float middle_line = stroke(p.x, thin * 0.5) * step(inner, 0.0) * crest_share * 0.7;
	float halo = (exp(-abs(outer) * 26.0) + exp(-abs(inner) * 30.0) * crest_share * 0.6) * shine;
	float edge = 1.0 - smoothstep(0.62, 0.78, length(p));
	ALBEDO = color.rgb * (1.0 + flash);
	ALPHA = clamp((max(lines, middle_line) + halo * (1.0 + flash)) * strength * (1.0 + flash * 0.5), 0.0, 1.0) * edge * color.a;
}
