shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

// The battlefield floor. A small map says what grows where; noise frays the borders to single pixels.
// Everything is worked out per art pixel (25 to the metre), so it matches the sprites at any zoom.
uniform sampler2D tiles : source_color, filter_nearest, repeat_disable;
uniform sampler2D area_map : filter_linear, repeat_disable;     // r path, g grass, b wet, a baked shade
uniform sampler2D light_map : filter_linear, repeat_disable;    // torchlight that never moves
uniform sampler2D noise : filter_nearest, repeat_enable;
uniform vec4 area;                 // x, z, width, depth in metres
uniform vec2 grid = vec2(8.0, 6.0);
uniform float tile_earth = 0.0;
uniform float tile_path = 17.0;
uniform float tile_grass = 1.0;
uniform float tile_wet = 16.0;
uniform float tile_rock = 24.0;
uniform vec3 sky : source_color = vec3(0.5, 0.6, 0.7);
uniform vec3 deep : source_color = vec3(0.10, 0.16, 0.22);
uniform float flicker = 1.0;

varying vec3 world;
varying vec3 face;

void vertex() {
	world = VERTEX;
	face = NORMAL;
}

vec3 tile_at(float id, vec2 m) {
	// Each repeat is turned a different way, so the eye finds no grid
	vec2 cell = floor(m / 1.28);
	vec2 f = fract(m / 1.28);
	float h = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	f = h < 0.25 ? f : h < 0.5 ? vec2(1.0 - f.x, f.y) : h < 0.75 ? vec2(f.x, 1.0 - f.y) : vec2(1.0) - f;
	return texture(tiles, (vec2(mod(id, grid.x), floor(id / grid.x)) + clamp(f, 0.002, 0.998)) / grid).rgb;
}

void fragment() {
	vec2 px = (floor(world.xz * 25.0) + 0.5) / 25.0;
	vec2 at = (px - area.xy) / area.zw;
	vec4 m = texture(area_map, at);
	vec4 n = texture(noise, px * 25.0 / 128.0);
	float fray = (n.r - 0.5) * 0.62 + (n.g - 0.5) * 0.30;
	vec3 c;
	float rough = 1.0;
	float spec = 0.0;
	float steep = 1.0 - smoothstep(0.70, 0.72, face.y);
	if (steep > 0.5) {
		vec2 uv = vec2(abs(face.x) > abs(face.z) ? world.z : world.x, -world.y * 1.15);
		vec2 cell = clamp(fract(uv / 1.28), 0.002, 0.998);
		c = texture(tiles, (vec2(mod(tile_rock, grid.x), floor(tile_rock / grid.x)) + cell) / grid).rgb;
	} else {
		float grass = m.g + fray;
		float path = m.r + fray * 0.9;
		c = tile_at(path > 0.5 ? tile_path : tile_earth, px);
		c *= path > 0.5 && path < 0.56 ? 0.90 : 1.0;
		if (grass > 0.5) {
			c = tile_at(tile_grass, px);
			// The sod stands a little proud: a dark lip where it ends toward the camera, a light one behind
			vec4 below = texture(area_map, (px + vec2(0.0, 0.09) - area.xy) / area.zw);
			vec4 nb = texture(noise, (px + vec2(0.0, 0.08)) * 25.0 / 128.0);
			float gb = below.g + (nb.r - 0.5) * 0.62 + (nb.g - 0.5) * 0.30;
			c *= gb < 0.5 ? 0.58 : grass > 0.62 ? 0.94 + 0.16 * n.a : 1.10;
		}
		float wet = m.b + fray * 0.34;
		if (wet > 0.42) {
			c = tile_at(tile_wet, px) * (wet < 0.47 ? 0.80 : 1.0);
			rough = 0.75;
			spec = 0.15;
			if (wet > 0.70) {
				float wave = texture(noise, px * 0.10 + vec2(TIME * 0.012, TIME * 0.007)).r - texture(noise, px * 0.13 - vec2(TIME * 0.009, 0.0)).r;
				float glint = step(0.24, wave);
				c = mix(deep, sky, 0.06 + 0.16 * n.a) * (wet < 0.745 ? 0.62 : 1.0) + sky * glint * 0.30;
				rough = 0.40;
				spec = 0.5;
				NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(wave * 0.35, 0.0, (n.g - 0.5) * 0.12, 0.0)).xyz);
			}
		}
		// Loose dark and light specks, larger than one texture repeat
		c *= 0.93 + 0.14 * step(0.55, texture(noise, px * 0.045).a);
	}
	ALBEDO = c * m.a * 1.15;
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = c * texture(light_map, at).rgb * flicker;
}
