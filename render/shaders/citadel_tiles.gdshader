shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;

// Every wall, floor, tree and flag of the citadel. One material, so each terrace is one draw call.
// COLOR: r = tile number / 255, g = baked shade, b = glow, a = how freely the point sways in the wind.
// UV2.x = 1 marks parts that open up when somebody stands behind them.
//
// Torches and forges light the stone per vertex from the list below instead of with engine lights: the
// phone renderer allows eight of those per mesh, and a settlement at night needs three times as many.
const int LAMPS = 28;
uniform sampler2D tiles : source_color, filter_nearest, repeat_disable;
uniform vec2 grid = vec2(8.0, 6.0);
uniform vec4 lamp_at[LAMPS];                 // xyz, reach
uniform vec4 lamp_color[LAMPS];              // linear rgb times strength
uniform int lamp_count = 0;
uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform vec4 cut[8];                         // xyz of people who may be hidden, w = 1 when in use
uniform vec3 eye = vec3(0.0, 40.0, 40.0);
// What the dimension's weather has done to every stone and plank. Flames, runes and lit windows keep their colour.
uniform vec3 wash = vec3(1.0);
uniform float saturation = 1.0;

varying flat float tile;
varying vec3 lit;
varying vec3 world;
varying float opens;
varying float ruin;                          // UV2.y: grey, dark and cold, for a ward nobody has won back

void vertex() {
	tile = floor(COLOR.r * 255.0 + 0.5);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (COLOR.a > 0.01) {
		float gust = sin(TIME * 1.7 + world.x * 0.9 + world.z * 0.5) + 0.5 * sin(TIME * 4.1 + world.x * 2.3 + world.y * 3.0);
		VERTEX += vec3(gust * 0.09, 0.0, gust * 0.13 + 0.06) * COLOR.a;
	}
	opens = UV2.x;
	ruin = UV2.y;
	lit = vec3(0.0);
	if (!IN_SHADOW_PASS) {
		vec3 n = normalize(NORMAL);
		for (int i = 0; i < lamp_count; i++) {
			vec3 d = lamp_at[i].xyz - world;
			float r = lamp_at[i].w;
			float q = dot(d, d) / (r * r);
			if (q < 1.0) {
				float fall = (1.0 - q) * (1.0 - q);
				lit += lamp_color[i].rgb * fall * (0.35 + 0.65 * max(0.0, dot(n, normalize(d))));
			}
		}
	}
}

void fragment() {
	vec2 cell = vec2(mod(tile, grid.x), floor(tile / grid.x));
	vec2 uv = UV;
	float glow = COLOR.b;
	if (tile > 18.5 && tile < 19.5) {                      // water runs along v
		uv.y -= floor(TIME * 14.0) / 32.0;
		uv.x += floor(sin(TIME * 1.3 + UV.y * 2.0) * 1.5) / 32.0;
	} else if (tile > 24.5 && tile < 25.5) {               // flame
		uv.y += floor(TIME * 40.0) / 32.0;
		uv.x += floor(sin(TIME * 9.0) * 3.0) / 32.0;
		glow = 1.0;
	}
	vec3 c = texture(tiles, (cell + clamp(fract(uv), 0.002, 0.998)) / grid).rgb;
	if (tile > 23.5 && tile < 24.5) {                      // window: dark panes by day, lamplight by night
		c = mix(c * vec3(0.20, 0.27, 0.36), c, night);
		glow = night * 0.95;
	}
	if (opens > 0.5) {
		float dither = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy * 0.5), vec2(0.06711056, 0.00583715))));
		for (int i = 0; i < 8; i++) {
			if (cut[i].w > 0.5) {
				vec3 to_eye = normalize(eye - cut[i].xyz);
				vec3 rel = world - cut[i].xyz;
				float along = dot(rel, to_eye);
				if (along > 0.4 && length(rel - to_eye * along) < 0.95 + 0.30 * dither) {
					discard;
				}
			}
		}
	}
	if (glow < 0.05) {
		c = mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))), c, saturation) * wash;
	}
	glow *= 1.0 - ruin;
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))), 0.7 * ruin) * (1.0 - 0.45 * ruin);
	ALBEDO = c * COLOR.g;
	ROUGHNESS = 1.0;
	EMISSION = c * COLOR.g * lit + c * glow * (1.15 + 0.35 * night);
}
