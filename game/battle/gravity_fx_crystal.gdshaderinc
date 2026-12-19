// The look of our blood crystal, shared by the cluster and the spike shaders: dark flat facets lit
// from one side, a slow vein of light climbing inside, bright edges, and white-hot while it is new.
uniform vec4 color_deep : source_color = vec4(0.07, 0.0, 0.015, 1.0);
uniform vec4 color_mid : source_color = vec4(0.55, 0.01, 0.05, 1.0);
uniform vec4 color_edge : source_color = vec4(1.0, 0.26, 0.22, 1.0);
uniform vec4 color_hot : source_color = vec4(1.0, 0.72, 0.55, 1.0);
uniform float edge_intensity = 2.0;
uniform float edge_width = 0.05;
uniform float vein_intensity = 0.8;
uniform float vein_speed = 0.6;
uniform float hot_intensity = 2.4;
uniform float cool_time = 0.45;

varying float heat;

vec3 crystal_colour(vec3 normal, vec3 view, vec3 marks, vec2 uv) {
	float lit = clamp(dot(normal, normalize(vec3(0.45, 0.7, 0.55))) * 0.5 + 0.5, 0.0, 1.0);
	vec3 col = mix(color_deep.rgb, color_mid.rgb, clamp(pow(lit, 2.5) * 0.85 + (uv.y - 0.5) * 0.7, 0.0, 1.0));
	float vein = pow(0.5 + 0.5 * sin((uv.x * 2.2 + uv.y * 3.0 - fx_age * vein_speed) * TAU), 8.0);
	col += color_mid.rgb * vein * vein_intensity;
	float rim = pow(1.0 - clamp(abs(dot(normal, view)), 0.0, 1.0), 3.0);
	col += color_edge.rgb * rim * 0.6;
	float near_edge = min(marks.r, min(marks.g, marks.b));
	float line = 1.0 - smoothstep(0.0, edge_width + fwidth(near_edge) * 1.2, near_edge);
	col += color_edge.rgb * line * edge_intensity * (0.35 + 0.65 * uv.x);
	col += color_hot.rgb * heat * hot_intensity * (0.4 + 0.6 * line);
	return col;
}
