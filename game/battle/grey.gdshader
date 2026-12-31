shader_type canvas_item;
// Takes the colour out of what it is on: a fallen hero's picture (HeroTile).

uniform float shade = 1.0;  // how bright the grey is

void fragment() {
	COLOR = vec4(vec3(dot(COLOR.rgb, vec3(0.299, 0.587, 0.114)) * shade), COLOR.a);
}
