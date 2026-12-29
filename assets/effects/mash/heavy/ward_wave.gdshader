shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// The thin wave that runs over the floor from Mash's shield along the row of her party. +Z of the scene is the way to the enemies:
// the ring fades out toward them and behind her, so it only runs to her left and right, where the heroes stand.
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float reach = 8.5;  // metres at progress 1, half the size of the plane
uniform vec3 core : source_color = vec3(0.95, 0.97, 1.0);
uniform vec3 edge : source_color = vec3(0.62, 0.5, 1.0);
uniform float glow = 1.6;
uniform float line = 0.035;  // metres
uniform float tail = 0.5;  // metres of soft light behind the edge
varying vec2 place;

void vertex() {
	place = VERTEX.xz;
}

void fragment() {
	float far = length(place);
	float at = progress * reach;
	float away = at - far;  // above 0: the edge has passed
	float soft = max(fwidth(far), 0.001);
	float front = 1.0 - smoothstep(line, line + soft * 1.5, abs(away));
	float second = (1.0 - smoothstep(line * 0.4, line * 0.4 + soft * 1.5, abs(away - 0.32))) * 0.4;
	float behind = step(0.0, away) * exp(-away / tail * 3.0) * 0.16;
	float from_front = degrees(acos(clamp(place.y / max(far, 0.001), -1.0, 1.0)));
	float side = smoothstep(28.0, 62.0, from_front) * (1.0 - smoothstep(118.0, 152.0, from_front));
	side = mix(1.0, side, smoothstep(0.4, 1.4, far));  // round her own feet it is a whole small ring
	float life = 1.0 - smoothstep(0.72, 0.98, progress);
	ALBEDO = mix(edge, core, front) * glow;
	ALPHA = clamp(front + second + behind, 0.0, 1.0) * side * life;
}
