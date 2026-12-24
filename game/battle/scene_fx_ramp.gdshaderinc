// The body of the two ramp shaders (scene_fx_ramp: laid over the picture, scene_fx_ramp_add: added as light).
// The texture is data, not a colour: R the shape, G how hot each spot is, B the order it appears and dies in.
// Everything that differs between two spawns is an instance uniform, so spawns share one material.

instance uniform float reveal = 1.0;
instance uniform float erode = 0.0;
instance uniform float strength = 1.0;
instance uniform float turn = 0.0;    // radians, counted to the left
instance uniform float age = 0.0;     // seconds
instance uniform float variant = 0.0; // slides the noise, so two hits break differently
instance uniform float holes_at = 0.0; // where the noise for the holes is read; stays put when the layer says so
instance uniform float floor_y = 0.0;
instance uniform float heat = 1.0;    // the hot tone against its full brightness
instance uniform float flip = 1.0;    // -1 draws a card upside down (before it is turned)
instance uniform float dim = 1.0;     // how much of the arena's light is left, for layers in the ground's own colours
instance uniform float cooling = 0.0; // living fire: 0 as hot as painted, 1 burnt out to smoke
instance uniform float cell = 0.0;    // which little picture of the flipbook shows (bits pick their own by age)

uniform sampler2D shape_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable; // how far the solid things are
// Plain light amounts, above 1 for hot cores; vec3 without a colour hint, so nothing converts or clamps them.
uniform vec3 low;
uniform vec3 mid;
uniform vec3 high;
uniform bool soft = false;
uniform int facing = 0; // 0 as placed, 1 to the camera, 2 around its own long (Y) axis
uniform bool bits = false;
uniform vec2 flipbook = vec2(1.0);
uniform float pull = 0.0;
uniform float noise_tiles = 1.0;
uniform float by_order = 0.3;
uniform float rim = 0.06;
uniform float waver = 0.0;
uniform float waver_speed = 3.0;
uniform float floor_fade = 0.0;
uniform float body_fade = 0.0; // metres in front of a body or the floor over which it fades in
uniform float edge_soft = 0.0; // 0 a clean cut outline, above 0 a soft one
uniform float opacity = 1.0;
uniform float sway = 0.0;      // bits: metres the air carries them from side to side
uniform float sway_turns = 1.5;
uniform float twinkles = 0.0;  // bits: flashes over a life
// Living fire: noise climbs and curls through the picture and moves the heat about, so one cloud holds a bright core,
// orange, the body tone, the dark tone and smoke, and none of them stands still. 0 = the picture's own flat tones.
uniform float churn = 0.0;       // how far the noise moves the heat
uniform float churn_tiles = 1.0; // pictures of noise across the card
uniform float churn_speed = 0.3; // how many of them climb past in a second
uniform float curl = 0.2;        // how far the noise bends itself
uniform vec3 ash = vec3(0.0);    // what burnt-out fire turns into
uniform float boil = 0.0; // how far the outline is redrawn, share of the picture

varying float v_erode;
varying float v_height;
varying flat vec2 v_cell;
varying flat float v_variant;
varying flat float v_holes;
varying flat float v_mirror;
varying flat float v_twinkle;

void vertex() {
	v_erode = erode;
	v_cell = vec2(mod(cell, flipbook.x), floor(cell / flipbook.x));
	v_variant = variant;
	v_holes = holes_at;
	v_mirror = 0.0;
	v_twinkle = 1.0;
	vec3 carried = vec3(0.0);
	float roll = turn;
	if (bits) {
		v_erode = 1.0 - COLOR.a; // the particle's colour ramp carries the erosion curve
		roll += INSTANCE_CUSTOM.x;
		float cells = flipbook.x * flipbook.y;
		float at = floor(clamp(INSTANCE_CUSTOM.y, 0.0, 0.999) * cells);
		v_cell = vec2(mod(at, flipbook.x), floor(at / flipbook.x));
		v_variant += float(INSTANCE_ID) * 0.37;
		v_holes += float(INSTANCE_ID) * 0.37;
		v_mirror = cells > 1.0 ? float(INSTANCE_ID % 2) : 0.0; // half the smoke puffs are drawn mirrored
		float own = float(INSTANCE_ID) * 2.4;
		float at_age = INSTANCE_CUSTOM.y * 6.2832;
		if (sway > 0.0) {
			carried = vec3(sin(at_age * sway_turns + own), 0.4 * sin(at_age * sway_turns * 1.7 + own * 1.3), cos(at_age * sway_turns * 0.8 + own)) * sway * INSTANCE_CUSTOM.y;
		}
		if (twinkles > 0.0) {
			v_twinkle = 0.12 + 0.88 * pow(0.5 + 0.5 * sin(at_age * twinkles + own * 2.0), 3.0);
		}
	}
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 to_camera = CAMERA_POSITION_WORLD - origin;
	vec3 world;
	if (facing == 1) {
		vec2 p = VERTEX.xy * vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz) * flip);
		p = vec2(p.x * cos(roll) - p.y * sin(roll), p.x * sin(roll) + p.y * cos(roll));
		world = origin + INV_VIEW_MATRIX[0].xyz * p.x + INV_VIEW_MATRIX[1].xyz * p.y;
	} else if (facing == 2) {
		vec3 along = MODEL_MATRIX[1].xyz;
		vec3 side = cross(along, to_camera);
		side = length(side) > 0.0001 ? normalize(side) : INV_VIEW_MATRIX[0].xyz;
		world = origin + side * VERTEX.x * length(MODEL_MATRIX[0].xyz) + along * VERTEX.y;
	} else {
		vec2 p = vec2(VERTEX.x * cos(roll) - VERTEX.y * sin(roll), VERTEX.x * sin(roll) + VERTEX.y * cos(roll));
		world = (MODEL_MATRIX * vec4(p, VERTEX.z, 1.0)).xyz;
	}
	world += carried;
	v_height = world.y - floor_y;
	world += normalize(CAMERA_POSITION_WORLD - world) * pull;
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

// 0 or 1 with a one-pixel soft border, whatever the size on screen.
float cut(float value, float at) {
	return clamp((value - at) / max(fwidth(value), 0.0001) + 0.5, 0.0, 1.0);
}

// The five tones of living fire for a heat of 0 (smoke) to 1 (white-hot). `grain` gives each tone its own light and dark.
vec3 fire_tone(float warm, float grain, vec3 hot) {
	vec3 orange = mix(mid, high, 0.2);
	vec3 smoke = ash * mix(0.55, 1.6, smoothstep(0.35, 0.65, grain));
	vec3 col = mix(smoke, low, cut(warm, 0.2));
	col = mix(col, mid, cut(warm, 0.38));
	col = mix(col, orange, cut(warm, 0.58));
	col = mix(col, hot, cut(warm, 0.8));
	return col * mix(0.75, 1.25, grain);
}

void fragment() {
	vec2 uv = vec2(mix(UV.x, 1.0 - UV.x, v_mirror), UV.y);
	if (boil > 0.0) {
		vec2 at = UV * 0.8 + vec2(v_variant, v_variant * 1.7);
		uv += (vec2(texture(noise_tex, at).r, texture(noise_tex, at + 0.5).r) - 0.5) * boil;
	}
	if (waver > 0.0) {
		float n = texture(noise_tex, vec2(uv.x * 0.35 + v_variant, uv.y * 0.6 - age * waver_speed)).r - 0.5;
		uv.x += n * waver * uv.y * uv.y * 2.0;
	}
	vec4 t = texture(shape_tex, (clamp(uv, 0.0, 1.0) + v_cell) / flipbook);
	if (soft) {
		ALBEDO = mid * dim;
		ALPHA = t.r * strength;
	} else {
		float order = t.b;
		float shape = edge_soft > 0.0 ? smoothstep(0.5 - edge_soft, 0.5 + edge_soft, t.r) : cut(t.r, 0.5);
		float a = shape * smoothstep(order - 0.03, order + 0.03, reveal * 1.06 - 0.03);
		vec3 hot = high * heat;
		vec3 col = mix(low, mid, cut(t.g, 0.25));
		col = mix(col, hot, cut(t.g, 0.75));
		vec2 climbs = vec2(0.0);
		if (churn > 0.0) {
			vec2 at = UV * churn_tiles + vec2(v_holes * 1.9, v_holes);
			climbs.y = age * churn_speed;
			vec2 bend = vec2(texture(noise_tex, at * 0.6 + climbs * 0.5).r, texture(noise_tex, at * 0.6 + climbs * 0.35 + 0.37).r) - 0.5;
			float big = texture(noise_tex, at + climbs + bend * curl).r;
			float fine = texture(noise_tex, at * 2.6 + climbs * 1.8 + bend * curl * 2.0).r;
			float grain = big * 0.62 + fine * 0.38;
			hot = mix(mix(mid, high, 0.2), high, heat); // dimmed fire is orange, not dark yellow
			col = fire_tone(0.12 + 0.76 * t.g + (grain - 0.5) * churn - cooling, grain, hot);
		}
		if (v_erode > 0.0) {
			float n = texture(noise_tex, UV * noise_tiles + vec2(v_holes, v_holes * 0.7) + climbs * 0.4).r;
			float left = mix(n, order, by_order) - v_erode * 1.02;
			a *= cut(left, 0.0);
			col = mix(hot, col, rim > 0.0 ? cut(left, rim * min(v_erode * 4.0, 1.0)) : 1.0);
		}
		ALBEDO = col * dim;
		ALPHA = a * strength;
	}
	if (floor_fade > 0.0) {
		float uneven = floor_fade * 0.7 * texture(noise_tex, UV * 1.3 + v_holes).r; // a card has no straight foot
		ALPHA *= smoothstep(uneven, uneven + floor_fade, v_height);
	}
	if (body_fade > 0.0) {
		vec4 solid = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
		ALPHA *= smoothstep(0.0, body_fade, VERTEX.z - solid.z / solid.w);
	}
	ALPHA *= opacity * v_twinkle;
}
