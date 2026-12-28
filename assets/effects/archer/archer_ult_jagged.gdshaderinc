// A jagged burst drawn round a point: long and short spikes, 1 inside, 0 outside. `at` runs from the heart, y up, in sizes.
float jag_reach(float turn, float count, float seed, float thin) {
	float place = turn * count;
	float cell = mod(floor(place), count);
	float tall = fract(sin(cell * 91.73 + seed * 47.31) * 4375.53);
	float off = abs(fract(place) - 0.5) * 2.0;
	return mix(0.25, 1.0, tall) * pow(1.0 - off, thin);
}

float jagged(vec2 at, float seed, float edge) {
	float far = length(at);
	float turn = atan(at.y, at.x) / 6.2831853 + 0.5;
	float reach = max(jag_reach(turn, 23.0, seed, 0.8), jag_reach(turn, 41.0, seed + 3.7, 0.6) * 0.8);
	reach = max(reach, 0.3);
	return 1.0 - smoothstep(reach * (1.0 - edge), reach, far);
}
