uniform vec4 core_color : source_color = vec4(0.23, 0.085, 0.05, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.36, 0.08, 1.0);
uniform float core_alpha : hint_range(0.0, 1.0) = 0.93;
uniform float rim_alpha : hint_range(0.0, 1.0) = 0.98;
uniform float glow = 1.0;
// how much the fixed light shades it: 1 for armour, 0 for anything that is light itself
uniform float shading : hint_range(0.0, 1.0) = 1.0;
uniform float flow_strength : hint_range(0.0, 1.0) = 0.0;
// metres of the giant: nothing below x, whole above y. x == y turns it off.
uniform vec2 dissolve = vec2(0.0, 0.0);
instance uniform float fade : hint_range(0.0, 1.0) = 0.0;

varying vec3 local_spot;
varying vec3 world_spot;

void vertex() {
	local_spot = VERTEX;
	world_spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float noise(vec3 p) {
	return 0.5 + 0.25 * (sin(p.x * 2.7 + sin(p.y * 1.9)) * sin(p.z * 2.3 + sin(p.x * 1.3)) + sin(p.y * 3.1 + p.z) * sin(p.x * 1.7 - p.y));
}

void fragment() {
	vec3 normal = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - facing, 2.2);
	float lit = mix(1.0, mix(0.22, 1.9, smoothstep(-0.25, 0.85, dot(normal, normalize(vec3(-0.45, 0.7, 0.55))))), shading);
	float rise = world_spot.y - TIME * 2.0;
	float flow = 1.0 + flow_strength * sin(world_spot.x * 4.0 + sin(rise * 2.1)) * sin(rise * 3.0 + world_spot.z * 2.4);
	vec3 colour = mix(core_color.rgb * lit, rim_color.rgb, rim) * glow * flow;
	float alpha = clamp(mix(core_alpha, rim_alpha, rim) * flow, 0.0, 1.0);
	if (dissolve.y > dissolve.x) {
		float height = local_spot.y + (noise(local_spot * 1.6 - vec3(0.0, TIME * 0.7, 0.0)) - 0.5) * 2.2;
		float keep = smoothstep(dissolve.x, dissolve.y, height);
		colour += vec3(1.0, 0.38, 0.05) * smoothstep(0.0, 0.25, keep) * (1.0 - smoothstep(0.25, 0.6, keep));
		alpha *= keep;
	}
	ALBEDO = colour;
	ALPHA = alpha * (1.0 - fade);
	if (ALPHA < 0.03) {
		discard;
	}
}
