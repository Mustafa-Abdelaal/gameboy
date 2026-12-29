shader_type canvas_item;
// The last blow, drawn over the whole picture as Star Rail does: black with a white crown, white with a black burst, black with
// a white fan, then a great white light, warm along the ground and cyan above, that the fire grows out of. It lies under the battle display and is not
// changed by the scene's own light, so white is white and black is black.
#include "archer_ult_jagged.gdshaderinc"

uniform float t;
uniform float stage;     // 0 nothing, 1 to 4 the drawings
uniform float left = 1.0;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 teal : source_color = vec3(0.05, 0.08, 0.11);
uniform vec3 warm : source_color = vec3(1.0, 0.62, 0.16);
uniform vec3 cyan : source_color = vec3(0.1, 0.78, 0.95);

float rays(vec2 way, float wide, float seed) {
	float a = atan(way.y, way.x);
	return textureLod(noise, vec2(a * wide + seed, seed * 1.7), 1.0).r;
}

void fragment() {
	vec2 at = (SCREEN_UV - vec2(0.52, 0.74)) * vec2(16.0 / 9.0, -1.0);
	at.y *= at.y < 0.0 ? 2.2 : 1.0;
	float far = length(at);
	float spoke = rays(at, 0.9, 0.31);
	float fine = rays(at, 2.6, 0.77);
	vec3 color = vec3(0.0);
	float cover = 1.0;
	if (stage < 0.5) {
		cover = 0.0;
	} else if (stage < 1.5) {
		float crown = jagged((at + vec2(0.04, 0.05)) / vec2(0.36, 0.38), 2.0, 0.35);
		float soft = smoothstep(0.45, 0.8, spoke) * exp(-far * 5.0) * 0.8;
		color = vec3(crown + soft + exp(-far * 9.0) * 0.6);
	} else if (stage < 2.5) {
		float burst = jagged(at / vec2(0.62, 0.62), 5.0, 0.3);
		float grey = smoothstep(0.42, 0.75, spoke * 0.7 + fine * 0.3) * (1.0 - smoothstep(0.35, 0.95, far));
		float holes = smoothstep(0.66, 0.74, fine) * step(far, 0.3) * step(0.08, far);
		color = vec3(1.0 - max(burst * (1.0 - holes), grey * 0.75));
	} else if (stage < 3.5) {
		float burst = jagged(at / vec2(0.66, 0.6), 9.0, 0.3);
		float grey = smoothstep(0.45, 0.8, spoke) * (1.0 - smoothstep(0.5, 1.5, far)) * 0.75;
		float flecks = smoothstep(0.7, 0.76, fine) * step(0.12, far) * step(far, 0.34);
		color = vec3(max(burst - flecks * 0.8, grey));
	} else {
		float heart = 1.0 - smoothstep(0.5, 1.0, length(at / vec2(0.78, 0.44)) - (fine - 0.5) * 1.1 - (spoke - 0.5) * 0.7);
		float glow = exp(-max(length(at / vec2(1.3, 0.9)) - 0.35, 0.0) * 3.2);
		float beam = smoothstep(0.45, 0.72, spoke * 0.6 + fine * 0.4) * (1.0 - smoothstep(0.7, 2.0, far) * 0.5);
		color = teal * (1.0 - far * 0.35) + cyan * beam * 0.75 * smoothstep(-0.05, 0.35, at.y);
		float low = 1.0 - smoothstep(0.1, 0.55, at.y);
		color = mix(color, mix(vec3(0.7, 0.93, 1.0), warm, low), clamp(glow * glow * 1.1, 0.0, 1.0));
		color = mix(color, vec3(1.0), heart);
		// it burns out from the edge, the heart last
		cover = clamp(left * 1.6 - (1.0 - max(heart, glow)) * (1.0 - left) * 1.6, 0.0, 1.0);
	}
	COLOR = vec4(color, cover);
}
