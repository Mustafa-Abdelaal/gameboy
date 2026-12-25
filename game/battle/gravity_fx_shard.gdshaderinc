// The look of the big blood crystals (Mydei's ultimate), shared by the shard mesh and the spike swarm.
// It reads meshes baked by tools/hsr/bake_crystal_meshes.gd: a dark red body with painted facets,
// broken planes that seem to lie deep inside, bright cut edges, a pale glowing outline and tips, and
// glints that wander. It is drawn solid (cheap, sorts right); the see-through feel comes from the
// inner planes, which slide against the surface when the camera moves.
uniform sampler2D facet_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D depth_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cut_map : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec4 color_deep : source_color = vec4(0.05, 0.0, 0.02, 1.0);
uniform vec4 color_body : source_color = vec4(0.62, 0.012, 0.05, 1.0);
uniform vec4 color_pale : source_color = vec4(1.0, 0.36, 0.42, 1.0);
uniform vec4 color_rim : source_color = vec4(1.0, 0.62, 0.7, 1.0);
uniform vec4 color_hot : source_color = vec4(1.0, 0.8, 0.82, 1.0);
uniform float facet_tiling = 1.0;
uniform float paint_intensity = 1.0;
// How far the inner planes lie behind the surface (share of the picture), how big and how bright.
uniform float depth = 0.12;
uniform float depth_tiling = 0.8;
uniform float inner_intensity = 1.0;
uniform float rim_power = 3.0;
uniform float rim_intensity = 1.4;
// Cut edges: the sharp line's width in metres, and the soft light beside it.
uniform float edge_width = 0.012;
uniform float edge_glow_width = 0.07;
uniform float edge_intensity = 1.6;
uniform float tip_power = 4.0;
uniform float tip_intensity = 0.7;
uniform float glint_intensity = 1.6;
uniform float glint_speed = 0.5;
uniform float hot_intensity = 2.2;
uniform float cool_time = 0.45;
// Share of the shards that stay pale and glowing.
uniform float pale_share = 0.0;
// How high up a pale shard starts to glow, and where it is fully pale.
uniform float hot_from = 0.1;
uniform float hot_to = 0.8;
// Shares of the facets that are near-black, and that catch the light (and how bright those are).
uniform float dark_share = 0.0;
uniform float bright_share = 0.0;
uniform float bright_intensity = 1.0;
// How far (metres) the facets fly apart while the layer fades.
uniform float shatter = 0.35;
// The Star Rail look, off at 0 (a shard keeps the look above). `side_contrast`: how far a facet turned away
// from `sun_from` (the camera's own axes: right, up, toward the lens) falls to near-black, the cut between
// the two sides lying between `side_from` and `side_to` (0 = facing away, 1 = facing the light).
uniform float side_contrast = 0.0;
uniform vec3 sun_from = vec3(0.35, 0.8, 0.45);
uniform float side_from = 0.4;
uniform float side_to = 0.6;
uniform float side_floor = 0.05;
// Light that seems to sit inside the crystal: strongest where the camera looks straight into a facet.
uniform vec4 color_core : source_color = vec4(1.0, 0.1, 0.16, 1.0);
uniform float core_glow = 0.0;
uniform float core_power = 2.0;
// How far the tip and the cut edges go to white-hot (color_hot) instead of the rim colour.
uniform float white_tips = 0.0;

varying float heat;
varying vec3 soft_normal;
varying vec3 edges;
varying float pale;

vec3 shard_colour(vec3 normal, vec3 view, vec3 tangent, vec3 binormal, vec2 uv, vec2 info) {
	info = clamp(info, 0.0, 1.0);  // pow() of a hair below zero is not a number, and the glow spreads it
	vec3 soft = normalize(soft_normal + vec3(0.0, 0.0, 0.0001));
	vec3 n = normalize(normal);
	vec2 at = uv * facet_tiling;
	vec3 paint = texture(facet_map, at).rgb;
	float lit = dot(paint, vec3(0.45, 0.3, 0.25));

	// Two layers of broken planes behind the surface.
	vec2 slide = vec2(dot(view, tangent), dot(view, binormal)) / max(abs(dot(view, n)), 0.35);
	float near_plane = texture(depth_map, at * depth_tiling - slide * depth + info.y * 0.37).r;
	float far_plane = texture(depth_map, at * depth_tiling * 1.7 - slide * depth * 2.6 + info.y * 0.71 + 0.31).r;
	float inner = near_plane * near_plane * 0.75 + pow(far_plane, 3.0) * 0.9;

	// A steady light from above gives each flat facet its own shade.
	float side = clamp(dot(n, normalize(sun_from)) * 0.5 + 0.5, 0.0, 1.0);
	float shade = clamp(side * side * 0.85 + (info.y - 0.5) * 0.7, 0.0, 1.0);
	vec3 col = mix(color_deep.rgb, color_body.rgb, clamp(shade * shade * 0.75 + lit * paint_intensity * 0.55, 0.0, 1.0));
	col += color_body.rgb * inner * inner_intensity * (0.45 + 0.55 * info.x);
	col = mix(col, color_pale.rgb, clamp(smoothstep(0.42, 0.95, lit * paint_intensity) * 0.75 + pow(near_plane, 5.0) * 0.35 * inner_intensity, 0.0, 0.8) * (0.25 + 0.75 * info.x) * (0.35 + 0.65 * shade));

	// Each facet's own number again, stirred so it does not follow the shade above.
	float lot = fract(info.y * 7.77 + 0.13);
	col *= mix(1.0, 0.1, step(lot, dark_share));
	col += color_hot.rgb * step(1.0 - bright_share, lot) * bright_intensity * (0.35 + 0.65 * info.x);

	// The shadow side goes near-black; the glow inside still shows through it, weaker.
	float lit_side = smoothstep(side_from, side_to, side + (lot - 0.5) * 0.12);
	col *= mix(1.0, mix(side_floor, 1.0, lit_side), side_contrast);
	float look_in = pow(clamp(abs(dot(n, view)), 0.0, 1.0), core_power);
	col += color_core.rgb * core_glow * look_in * (0.2 + inner) * mix(0.3, 1.0, lit_side) * (1.0 - 0.6 * info.x);

	float rim = pow(1.0 - clamp(abs(dot(soft, view)), 0.0, 1.0), rim_power);
	col += color_rim.rgb * rim * rim_intensity * (0.3 + 0.7 * info.x);

	float d = min(edges.x, min(edges.y, edges.z));
	float line = 1.0 - smoothstep(edge_width * 0.4, edge_width + fwidth(d), d);
	float beside = exp(-d / max(edge_glow_width, 0.0001));
	vec3 edge_colour = mix(color_rim.rgb, color_hot.rgb, white_tips * (0.4 + 0.6 * info.x));
	col += (edge_colour * line + color_pale.rgb * beside * 0.35) * edge_intensity * (0.3 + 0.7 * info.x);

	col += mix(mix(color_pale.rgb, color_rim.rgb, info.x), color_hot.rgb, white_tips * info.x) * pow(info.x, tip_power) * tip_intensity;
	col = mix(col, mix(color_pale.rgb, color_hot.rgb, info.x) * (0.5 + 1.1 * info.x) + col * 0.4, pale * smoothstep(hot_from, hot_to, info.x));

	vec2 cut = texture(cut_map, at * 2.0).rg * 2.0 - 1.0;
	vec3 bent = normalize(n + (tangent * cut.x + binormal * cut.y) * 0.8);
	float a = fx_age * glint_speed + info.y * TAU;
	vec3 lamp = normalize(vec3(sin(a) * 0.8, 0.45 + 0.4 * cos(a * 0.7), 0.6));
	col += color_hot.rgb * pow(clamp(dot(reflect(-view, bent), lamp), 0.0, 1.0), 48.0) * glint_intensity;

	// New-born shards glow from the tip down and keep their facets.
	col = col * (1.0 + heat * hot_intensity) + color_hot.rgb * info.x * info.x * info.x * heat * hot_intensity;
	return col.r >= 0.0 ? min(col, vec3(6.0)) : color_body.rgb;  // never hand on "not a number": the glow spreads it
}

// While the layer fades its facets fly apart and go out one by one. Call from vertex and fragment.
vec3 shard_break(vec3 facet_normal, float random) {
	float gone = 1.0 - clamp(fx_fade, 0.0, 1.0);
	return (facet_normal * (0.3 + random) - vec3(0.0, gone * 0.6, 0.0)) * gone * shatter;
}

bool shard_lost(float random) {
	return fx_fade <= 0.001 || random * 0.97 > fx_fade * 1.6;
}
